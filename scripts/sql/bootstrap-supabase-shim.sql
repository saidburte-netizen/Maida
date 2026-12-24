-- Local/CI bootstrap for running the migrations on a plain PostgreSQL instance
-- or on a throwaway database inside the Supabase local Postgres cluster.
-- It recreates only the Supabase-owned objects the migrations depend on.
-- Never run this against staging or production.

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create extension if not exists pgtap with schema extensions;

do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'anon') then
        create role anon nologin noinherit;
    end if;
    if not exists (select 1 from pg_roles where rolname = 'authenticated') then
        create role authenticated nologin noinherit;
    end if;
    if not exists (select 1 from pg_roles where rolname = 'service_role') then
        create role service_role nologin noinherit bypassrls;
    end if;
end
$$;

-- Supabase-managed clusters already own this role and only superusers may
-- alter it. Plain PostgreSQL installations still need the attribute set.
do $$
begin
    if not exists (
        select 1
        from pg_roles
        where rolname = 'service_role'
          and rolbypassrls
    ) then
        begin
            execute 'alter role service_role bypassrls';
        exception
            when insufficient_privilege then
                raise notice 'service_role already managed by the platform';
        end;
    end if;
end
$$;

create schema if not exists auth;

create table if not exists auth.users (
    instance_id uuid,
    id uuid primary key,
    aud text,
    role text,
    email text,
    encrypted_password text,
    email_confirmed_at timestamptz,
    phone text,
    phone_confirmed_at timestamptz,
    raw_app_meta_data jsonb default '{}'::jsonb,
    raw_user_meta_data jsonb default '{}'::jsonb,
    created_at timestamptz default now(),
    updated_at timestamptz default now(),
    last_sign_in_at timestamptz
);

-- Existing local clusters created before staff last-sign-in support.
alter table if exists auth.users
    add column if not exists last_sign_in_at timestamptz;

create or replace function auth.uid()
returns uuid
language sql
stable
as $$
    select coalesce(
        nullif(current_setting('request.jwt.claim.sub', true), '')::uuid,
        (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')::uuid
    );
$$;

grant usage on schema auth to anon, authenticated, service_role;
grant select on auth.users to service_role;

create schema if not exists storage;

create table if not exists storage.buckets (
    id text primary key,
    name text not null,
    public boolean not null default false,
    file_size_limit bigint,
    allowed_mime_types text[]
);

create table if not exists storage.objects (
    id uuid primary key default gen_random_uuid(),
    bucket_id text references storage.buckets (id),
    name text not null,
    owner uuid,
    metadata jsonb,
    created_at timestamptz default now(),
    updated_at timestamptz default now()
);

create or replace function storage.foldername(p_name text)
returns text[]
language sql
immutable
as $$
    select (string_to_array(p_name, '/'))[
        1:greatest(array_length(string_to_array(p_name, '/'), 1) - 1, 0)
    ];
$$;

alter table storage.objects enable row level security;
grant usage on schema storage to anon, authenticated, service_role;
grant select, insert, update, delete on storage.objects to authenticated;
grant select, insert, update, delete on storage.buckets to authenticated;
grant all on storage.objects to service_role;
grant all on storage.buckets to service_role;

do $$
begin
    if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
        create publication supabase_realtime;
    end if;
end
$$;
