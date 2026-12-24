-- Maida operation roles/authorization deploy part 02
-- Source: supabase/migrations/20261223090100_active_staff_and_admin_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Active-staff enforcement, password-admin profile fields and admin-only
-- management RPCs. Service-role helpers validate the acting admin in SQL so
-- the Edge Function cannot bypass role checks.
alter table public.staff_profiles add column if not exists email text;

-- A disabled staff account keeps its role rows for display/reactivation but
-- loses every privilege because all role helpers now require an active
-- profile. Missing profile rows default to active for legacy staff accounts.
create or replace function public.is_active_staff(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.user_id = p_user_id
          and coalesce(sp.active, true)
    );
$$;

create or replace function public.has_role(p_role public.app_role)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.user_id = auth.uid()
          and sr.role = p_role
          and coalesce(sp.active, true)
    );
$$;

create or replace function public.has_any_role(p_roles public.app_role[])
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.user_id = auth.uid()
          and sr.role = any (p_roles)
          and coalesce(sp.active, true)
    );
$$;

create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select public.is_active_staff(auth.uid());
$$;

revoke all on function public.is_active_staff(uuid) from public, anon, authenticated;

grant execute on function public.is_active_staff(uuid) to service_role;

commit;
