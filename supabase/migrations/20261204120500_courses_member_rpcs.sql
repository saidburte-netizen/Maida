-- Maida SACCO · Part 6 of 10: member course RPCs (list, apply, withdraw, my enrollments). Needs: parts 1 and 5.
-- Safe to re-run.
begin;

-- Member side -----------------------------------------------------------------
create or replace function public.list_courses()
returns table (
    course_id uuid, code text, title text, title_am text, title_om text,
    summary text, description text, category text, offerings jsonb
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.is_staff() and not exists (
        select 1 from public.members as m where m.id = v_uid and m.status = 'verified') then
        raise exception 'not_verified: member is not verified';
    end if;

    return query
    select c.id, c.code, c.title, c.title_am, c.title_om, c.summary,
           c.description, c.category,
           coalesce((
               select jsonb_agg(jsonb_build_object(
                   'offering_id', o.id,
                   'title', o.title,
                   'starts_on', o.starts_on,
                   'ends_on', o.ends_on,
                   'capacity', o.capacity,
                   'seats_taken', (select count(*) from public.course_enrollments as e
                       where e.offering_id = o.id
                         and e.status in ('applied', 'approved', 'completed')),
                   'my_status', (select e.status from public.course_enrollments as e
                       where e.offering_id = o.id and e.member_id = v_uid)
               ) order by o.starts_on nulls last, o.created_at)
               from public.course_offerings as o
               where o.course_id = c.id and o.status = 'open'
           ), '[]'::jsonb)
    from public.courses as c
    where c.status = 'published'
    order by c.created_at desc;
end;
$$;

create or replace function public.apply_for_course(p_offering_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_verified();
    v_off public.course_offerings;
    v_course_status text;
    v_taken integer;
    v_enr public.course_enrollments;
begin
    select * into v_off from public.course_offerings as o
    where o.id = p_offering_id for update;
    if not found then
        raise exception 'validation_failed: offering not found';
    end if;
    select c.status into v_course_status from public.courses as c where c.id = v_off.course_id;
    if v_course_status <> 'published' or v_off.status <> 'open' then
        raise exception 'validation_failed: this course is not open for applications';
    end if;

    select * into v_enr from public.course_enrollments as e
    where e.offering_id = p_offering_id and e.member_id = v_uid;
    if found and v_enr.status in ('applied', 'approved', 'completed') then
        raise exception 'validation_failed: you have already applied (status %)', v_enr.status;
    end if;
    if found and v_enr.status = 'rejected' then
        raise exception 'validation_failed: your application was rejected';
    end if;

    select count(*) into v_taken from public.course_enrollments as e
    where e.offering_id = p_offering_id and e.status in ('applied', 'approved', 'completed');
    if v_off.capacity is not null and v_taken >= v_off.capacity then
        raise exception 'validation_failed: this offering is full';
    end if;

    if v_enr.id is not null then
        update public.course_enrollments
        set status = 'applied', decided_by = null, decided_at = null, decision_note = null
        where id = v_enr.id returning * into v_enr;
    else
        insert into public.course_enrollments (offering_id, member_id)
        values (p_offering_id, v_uid) returning * into v_enr;
    end if;

    perform public.write_audit(v_uid, 'course.applied', 'course_enrollments',
        v_enr.id::text, null, to_jsonb(v_enr), null);
    return jsonb_build_object('enrollment_id', v_enr.id, 'status', v_enr.status);
end;
$$;

create or replace function public.withdraw_course_application(p_enrollment_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_enr public.course_enrollments;
begin
    update public.course_enrollments
    set status = 'withdrawn'
    where id = p_enrollment_id and member_id = v_uid and status in ('applied', 'approved')
    returning * into v_enr;
    if not found then
        raise exception 'validation_failed: nothing to withdraw';
    end if;
    perform public.write_audit(v_uid, 'course.withdrawn', 'course_enrollments',
        v_enr.id::text, null, to_jsonb(v_enr), null);
    return jsonb_build_object('enrollment_id', v_enr.id, 'status', v_enr.status);
end;
$$;

create or replace function public.list_my_enrollments()
returns table (
    enrollment_id uuid, offering_id uuid, course_id uuid, course_title text,
    offering_title text, starts_on date, ends_on date, status text,
    decision_note text, certificate_no text, decided_at timestamptz,
    completed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    return query
    select e.id, o.id, c.id, c.title, o.title, o.starts_on, o.ends_on, e.status,
           e.decision_note, cert.certificate_no, e.decided_at, e.completed_at
    from public.course_enrollments as e
    join public.course_offerings as o on o.id = e.offering_id
    join public.courses as c on c.id = o.course_id
    left join public.certificates as cert on cert.enrollment_id = e.id
    where e.member_id = v_uid
    order by e.created_at desc;
end;
$$;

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
              'list_courses',
              'apply_for_course',
              'withdraw_course_application',
              'list_my_enrollments'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

commit;
