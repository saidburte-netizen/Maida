-- Maida SACCO · Part 8 of 10: staff profiles, duties, performance report. Needs: parts 3, 5 (performance reads KYC and enrollments).
-- Safe to re-run.
begin;

create table if not exists public.staff_profiles (
    user_id uuid primary key references auth.users (id) on delete cascade,
    display_name text not null check (length(trim(display_name)) > 0),
    title text,
    phone text,
    active boolean not null default true,
    created_by uuid references auth.users (id),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);
drop trigger if exists staff_profiles_set_updated_at on public.staff_profiles;
create trigger staff_profiles_set_updated_at before update on public.staff_profiles
for each row execute function public.set_updated_at();

create table if not exists public.duties (
    id uuid primary key default gen_random_uuid(),
    code text not null unique check (code ~ '^[a-z0-9_]{2,40}$'),
    title text not null,
    description text,
    active boolean not null default true,
    created_at timestamptz not null default now()
);

create table if not exists public.staff_duty_assignments (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users (id) on delete cascade,
    duty_id uuid not null references public.duties (id),
    assigned_by uuid references auth.users (id),
    assigned_at timestamptz not null default now(),
    ended_at timestamptz
);
create unique index if not exists duty_one_active_assignment
    on public.staff_duty_assignments (user_id, duty_id) where ended_at is null;

insert into public.duties (code, title, description) values
    ('kyc_review', 'KYC review', 'Review member identity documents'),
    ('member_review', 'Member approval', 'Approve or reject membership applications'),
    ('share_confirmation', 'Share confirmation', 'Confirm share purchases and redemptions'),
    ('cash_handling', 'Cash handling', 'Record cash receipts and payments'),
    ('pool_management', 'Liquidity and pools', 'Propose and manage liquidity pool policy'),
    ('course_management', 'Course management', 'Run courses and enrollments'),
    ('announcements', 'Announcements', 'Publish member announcements'),
    ('audit_oversight', 'Audit oversight', 'Review audit log and balances')
on conflict (code) do nothing;

create or replace function public.list_duties()
returns setof public.duties
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_auth();
    if not public.is_staff() then
        raise exception 'forbidden: staff only';
    end if;
    return query select * from public.duties as d where d.active order by d.title;
end;
$$;

create or replace function public.upsert_staff_profile(
    p_user_id uuid, p_display_name text, p_title text default null,
    p_phone text default null, p_active boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_row public.staff_profiles;
begin
    if not exists (select 1 from auth.users as u where u.id = p_user_id) then
        raise exception 'validation_failed: user not found';
    end if;
    insert into public.staff_profiles (user_id, display_name, title, phone, active, created_by)
    values (p_user_id, trim(p_display_name), p_title, p_phone, coalesce(p_active, true), v_uid)
    on conflict (user_id) do update
    set display_name = excluded.display_name, title = excluded.title,
        phone = excluded.phone, active = excluded.active
    returning * into v_row;
    perform public.write_audit(v_uid, 'staff.profile_saved', 'staff_profiles',
        v_row.user_id::text, null, to_jsonb(v_row), null);
    return to_jsonb(v_row);
exception
    when check_violation then
        raise exception 'validation_failed: display name is required';
end;
$$;

create or replace function public.list_staff()
returns table (
    user_id uuid, display_name text, title text, phone text, active boolean,
    roles text[], duties jsonb
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(
        array['board_chair', 'control_committee', 'admin']::public.app_role[]);
    return query
    select sr.user_id,
           coalesce(sp.display_name, m.full_name, '(no name)'),
           sp.title, coalesce(sp.phone, m.phone),
           coalesce(sp.active, true),
           array_agg(distinct sr.role::text order by sr.role::text),
           coalesce((
               select jsonb_agg(jsonb_build_object('code', d.code, 'title', d.title)
                   order by d.title)
               from public.staff_duty_assignments as a
               join public.duties as d on d.id = a.duty_id
               where a.user_id = sr.user_id and a.ended_at is null
           ), '[]'::jsonb)
    from public.staff_roles as sr
    left join public.staff_profiles as sp on sp.user_id = sr.user_id
    left join public.members as m on m.id = sr.user_id
    group by sr.user_id, sp.display_name, m.full_name, sp.title, sp.phone, m.phone, sp.active
    order by 2;
end;
$$;

create or replace function public.list_my_duties()
returns table (code text, title text, description text, assigned_at timestamptz)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.is_staff() then
        raise exception 'forbidden: staff only';
    end if;
    return query
    select d.code, d.title, d.description, a.assigned_at
    from public.staff_duty_assignments as a
    join public.duties as d on d.id = a.duty_id
    where a.user_id = v_uid and a.ended_at is null
    order by d.title;
end;
$$;

create or replace function public.assign_duty(p_user_id uuid, p_duty_code text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_duty public.duties;
begin
    if not exists (select 1 from public.staff_roles as sr where sr.user_id = p_user_id) then
        raise exception 'validation_failed: user is not staff';
    end if;
    select * into v_duty from public.duties as d where d.code = p_duty_code and d.active;
    if not found then
        raise exception 'validation_failed: unknown duty';
    end if;
    insert into public.staff_duty_assignments (user_id, duty_id, assigned_by)
    values (p_user_id, v_duty.id, v_uid)
    on conflict do nothing;
    perform public.write_audit(v_uid, 'staff.duty_assigned', 'staff_duty_assignments',
        p_user_id::text, null,
        jsonb_build_object('duty', p_duty_code), null);
    return jsonb_build_object('user_id', p_user_id, 'duty', p_duty_code, 'assigned', true);
end;
$$;

create or replace function public.end_duty(p_user_id uuid, p_duty_code text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
begin
    update public.staff_duty_assignments as a
    set ended_at = clock_timestamp()
    from public.duties as d
    where a.duty_id = d.id and d.code = p_duty_code
      and a.user_id = p_user_id and a.ended_at is null;
    perform public.write_audit(v_uid, 'staff.duty_ended', 'staff_duty_assignments',
        p_user_id::text, null, jsonb_build_object('duty', p_duty_code), null);
    return jsonb_build_object('user_id', p_user_id, 'duty', p_duty_code, 'ended', true);
end;
$$;

create or replace function public.deactivate_staff(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_role public.app_role;
begin
    if p_user_id = v_uid then
        raise exception 'validation_failed: you cannot deactivate yourself';
    end if;
    update public.staff_duty_assignments
    set ended_at = clock_timestamp()
    where user_id = p_user_id and ended_at is null;
    update public.staff_profiles set active = false where user_id = p_user_id;
    for v_role in select sr.role from public.staff_roles as sr where sr.user_id = p_user_id
    loop
        perform public.revoke_staff_role(p_user_id, v_role);
    end loop;
    perform public.write_audit(v_uid, 'staff.deactivated', 'staff_profiles',
        p_user_id::text, null, null, null);
    return jsonb_build_object('user_id', p_user_id, 'active', false);
end;
$$;

create or replace function public.get_staff_performance(
    p_from timestamptz default (clock_timestamp() - interval '30 days'),
    p_to timestamptz default clock_timestamp()
)
returns table (
    user_id uuid, display_name text, roles text[],
    kyc_reviewed bigint, kyc_approved bigint, kyc_avg_turnaround_minutes numeric,
    members_reviewed bigint, share_requests_decided bigint,
    approvals_decided bigint, enrollments_decided bigint,
    audit_actions bigint, last_active_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(
        array['board_chair', 'control_committee', 'admin']::public.app_role[]);
    return query
    with staff as (
        select sr.user_id as uid, array_agg(distinct sr.role::text) as roles
        from public.staff_roles as sr group by sr.user_id
    )
    select s.uid,
           coalesce(sp.display_name, m.full_name, '(no name)'),
           s.roles,
           (select count(*) from public.kyc_documents k
              where k.reviewed_by = s.uid and k.reviewed_at >= p_from and k.reviewed_at < p_to),
           (select count(*) from public.kyc_documents k
              where k.reviewed_by = s.uid and k.status = 'approved'
                and k.reviewed_at >= p_from and k.reviewed_at < p_to),
           (select round(avg(extract(epoch from (k.reviewed_at - k.created_at)) / 60.0), 1)
              from public.kyc_documents k
              where k.reviewed_by = s.uid and k.reviewed_at >= p_from and k.reviewed_at < p_to),
           (select count(*) from public.members mm
              where mm.reviewed_by = s.uid and mm.reviewed_at >= p_from and mm.reviewed_at < p_to),
           (select count(*) from public.share_requests r
              where r.reviewed_by = s.uid and r.reviewed_at >= p_from and r.reviewed_at < p_to),
           (select count(*) from public.approvals a
              where a.approved_by = s.uid and a.decided_at >= p_from and a.decided_at < p_to),
           (select count(*) from public.course_enrollments e
              where e.decided_by = s.uid and e.decided_at >= p_from and e.decided_at < p_to),
           (select count(*) from public.audit_log l
              where l.actor = s.uid and l.created_at >= p_from and l.created_at < p_to),
           (select max(l.created_at) from public.audit_log l where l.actor = s.uid)
    from staff as s
    left join public.staff_profiles as sp on sp.user_id = s.uid
    left join public.members as m on m.id = s.uid
    order by 2;
end;
$$;

alter table public.staff_profiles enable row level security;
alter table public.duties enable row level security;
alter table public.staff_duty_assignments enable row level security;
revoke all on public.staff_profiles, public.duties,
    public.staff_duty_assignments from anon, authenticated;

do $$
declare
    r record;
begin
    for r in
        select p.oid::regprocedure as sig
        from pg_proc as p
        join pg_namespace as n on n.oid = p.pronamespace
        where n.nspname = 'public'
          and p.proname = any (array[
              'list_duties',
              'upsert_staff_profile',
              'list_staff',
              'list_my_duties',
              'assign_duty',
              'end_duty',
              'deactivate_staff',
              'get_staff_performance'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

commit;
