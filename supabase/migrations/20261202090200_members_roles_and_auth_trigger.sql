-- Maida SACCO: members, staff roles and the auth.users onboarding trigger.
-- Rollback plan: docs/ROLLBACK.md#20261202090200.

begin;

create sequence if not exists public.member_no_seq start with 1 increment by 1;

create table if not exists public.members (
    id uuid primary key references auth.users (id) on delete cascade,
    member_no text not null unique
        default ('MD-' || lpad(nextval('public.member_no_seq')::text, 6, '0')),
    full_name text,
    phone text unique,
    email text,
    town text,
    occupation text,
    referrer_member_id uuid references public.members (id) on delete set null,
    id_photo_path text,
    status public.member_status not null default 'draft',
    reviewed_by uuid references auth.users (id),
    reviewed_at timestamptz,
    external_id text unique,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint members_member_no_format check (member_no ~ '^MD-[0-9]{6,}$')
);

create index if not exists members_status_idx on public.members (status);
create index if not exists members_referrer_idx on public.members (referrer_member_id);
create index if not exists members_email_idx on public.members (lower(email));
create index if not exists members_updated_at_idx on public.members (updated_at);

drop trigger if exists members_set_updated_at on public.members;
create trigger members_set_updated_at
before update on public.members
for each row execute function public.set_updated_at();

create table if not exists public.staff_roles (
    user_id uuid not null references auth.users (id) on delete cascade,
    role public.app_role not null,
    granted_by uuid references auth.users (id),
    granted_at timestamptz not null default now(),
    primary key (user_id, role)
);

create index if not exists staff_roles_role_idx on public.staff_roles (role);

-- Every auth user starts life as a draft member. Profile completion and
-- verification happen through RPCs, never through direct table writes.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    insert into public.members (id, phone, email, full_name)
    values (
        new.id,
        new.phone,
        new.email,
        nullif(new.raw_user_meta_data ->> 'full_name', '')
    )
    on conflict (id) do nothing;

    return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();

commit;
