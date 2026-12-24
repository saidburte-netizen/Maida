-- Maida operation roles/authorization deploy part 13
-- Source: supabase/migrations/20261223090300_role_permission_matrix.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Permission matrix for the operational roles plus disabled-staff blocking
-- on member-facing reads. KYC registration reviewers may inspect and decide
-- submissions; cashiers may confirm/reject purchase requests; accountants
-- and finance managers may read the cash ledger and balance checks.
create or replace function public.is_disabled_staff(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1 from public.staff_roles as sr where sr.user_id = p_user_id
    ) and not public.is_active_staff(p_user_id);
$$;

create or replace function public.require_verified()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_status public.member_status;
begin
    if public.is_disabled_staff(v_uid) then
        raise exception 'forbidden: staff account is disabled';
    end if;
    if public.has_role('control_committee'::public.app_role) then
        raise exception 'forbidden: control committee is read-only';
    end if;
    select m.status into v_status
    from public.members as m
    where m.id = v_uid;
    if v_status is distinct from 'verified' then
        raise exception 'not_verified: member is not verified';
    end if;
    return v_uid;
end;
$$;

create or replace function public.require_state_reader()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_status public.member_status;
begin
    if public.is_disabled_staff(v_uid) then
        raise exception 'forbidden: staff account is disabled';
    end if;
    if public.has_any_role(
        array[
            'secretary', 'treasurer', 'board_chair', 'control_committee',
            'admin', 'registration_reviewer', 'support', 'cashier',
            'loan_officer', 'accountant', 'finance_manager'
        ]::public.app_role[]
    ) then
        return v_uid;
    end if;
    select m.status into v_status
    from public.members as m
    where m.id = v_uid;
    if v_status = 'verified' then
        return v_uid;
    end if;
    raise exception 'forbidden: verified member or staff role required';
end;
$$;

create or replace function public.require_balance_reader()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.has_any_role(
        array[
            'control_committee', 'treasurer', 'board_chair', 'admin',
            'accountant', 'finance_manager'
        ]::public.app_role[]
    ) then
        raise exception 'forbidden: balance check requires an authorised finance or oversight role';
    end if;
    return v_uid;
end;
$$;

commit;
