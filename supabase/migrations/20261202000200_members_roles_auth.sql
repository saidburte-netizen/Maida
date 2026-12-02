begin;

create table if not exists public.members (
  id uuid primary key references auth.users(id) on delete cascade,
  member_no text unique generated always as ('MD-' || lpad(nextval('public.member_no_seq')::text, 6, '0')) stored,
  full_name text,
  phone text,
  email text,
  town text,
  occupation text,
  referrer_member_id uuid references public.members(id),
  id_photo_path text,
  status public.member_status not null default 'draft',
  reviewed_by uuid references public.members(id),
  reviewed_at timestamptz,
  external_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create sequence if not exists public.member_no_seq start 1;

-- Ensure member_no generation works if table existed before sequence; fallback handled by application/migration evolution.
create table if not exists public.staff_roles (
  user_id uuid not null references public.members(id) on delete cascade,
  role public.app_role not null,
  granted_by uuid references public.members(id),
  granted_at timestamptz not null default now(),
  primary key (user_id, role)
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.members (id, phone, status)
  values (new.id, new.phone, 'draft')
  on conflict (id) do nothing;
  insert into public.staff_roles (user_id, role, granted_by)
  values (new.id, 'member', new.id)
  on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end; $$;

drop trigger if exists members_set_updated_at on public.members;
create trigger members_set_updated_at before update on public.members
for each row execute function public.set_updated_at();

commit;
