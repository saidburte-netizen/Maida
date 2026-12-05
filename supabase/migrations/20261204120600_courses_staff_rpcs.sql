-- Maida SACCO · Part 7 of 10: staff course RPCs (save, publish, decide, complete with certificate). Needs: parts 1 and 5.
-- Safe to re-run.
begin;

-- Staff side ------------------------------------------------------------------
create or replace function public.save_course(
    p_id uuid, p_code text, p_title text, p_title_am text, p_title_om text,
    p_summary text, p_description text, p_category text default 'general'
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
    v_row public.courses;
begin
    if p_category not in ('entrepreneurship', 'financial_literacy', 'cooperative', 'general') then
        raise exception 'validation_failed: unknown category';
    end if;
    if p_code is null or p_code !~ '^[a-z0-9][a-z0-9-]{1,40}$' then
        raise exception 'validation_failed: code must be lowercase letters, digits and dashes';
    end if;
    if p_title is null or length(trim(p_title)) = 0 then
        raise exception 'validation_failed: title is required';
    end if;

    if p_id is null then
        insert into public.courses (code, title, title_am, title_om, summary,
            description, category, created_by)
        values (p_code, trim(p_title), p_title_am, p_title_om, p_summary,
            p_description, p_category, v_uid)
        returning * into v_row;
    else
        update public.courses
        set code = p_code, title = trim(p_title), title_am = p_title_am,
            title_om = p_title_om, summary = p_summary,
            description = p_description, category = p_category
        where id = p_id returning * into v_row;
        if not found then
            raise exception 'validation_failed: course not found';
        end if;
    end if;
    perform public.write_audit(v_uid, 'course.saved', 'courses', v_row.id::text,
        null, to_jsonb(v_row), null);
    return to_jsonb(v_row);
exception
    when unique_violation then
        raise exception 'validation_failed: course code already exists';
end;
$$;

create or replace function public.set_course_status(p_id uuid, p_status text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
    v_row public.courses;
begin
    if p_status not in ('draft', 'published', 'archived') then
        raise exception 'validation_failed: invalid status';
    end if;
    update public.courses set status = p_status where id = p_id returning * into v_row;
    if not found then
        raise exception 'validation_failed: course not found';
    end if;
    perform public.write_audit(v_uid, 'course.status', 'courses', v_row.id::text,
        null, jsonb_build_object('status', v_row.status), null);
    return jsonb_build_object('id', v_row.id, 'status', v_row.status);
end;
$$;

create or replace function public.save_offering(
    p_id uuid, p_course_id uuid, p_title text, p_starts_on date,
    p_ends_on date, p_capacity integer, p_status text default 'open'
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
    v_row public.course_offerings;
begin
    if p_status not in ('draft', 'open', 'closed', 'completed', 'cancelled') then
        raise exception 'validation_failed: invalid status';
    end if;
    if p_id is null then
        insert into public.course_offerings (course_id, title, starts_on, ends_on,
            capacity, status, created_by)
        values (p_course_id, trim(p_title), p_starts_on, p_ends_on, p_capacity,
            p_status, v_uid)
        returning * into v_row;
    else
        update public.course_offerings
        set title = trim(p_title), starts_on = p_starts_on, ends_on = p_ends_on,
            capacity = p_capacity, status = p_status
        where id = p_id returning * into v_row;
        if not found then
            raise exception 'validation_failed: offering not found';
        end if;
    end if;
    perform public.write_audit(v_uid, 'course.offering_saved', 'course_offerings',
        v_row.id::text, null, to_jsonb(v_row), null);
    return to_jsonb(v_row);
exception
    when foreign_key_violation or check_violation or not_null_violation then
        raise exception 'validation_failed: invalid offering data';
end;
$$;

create or replace function public.list_enrollments(
    p_offering_id uuid default null,
    p_status text default null,
    p_limit integer default 50,
    p_offset integer default 0
)
returns table (
    enrollment_id uuid, offering_id uuid, course_title text, offering_title text,
    member_id uuid, member_no text, full_name text, phone text, status text,
    created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(
        array['secretary', 'board_chair', 'control_committee', 'admin']::public.app_role[]);
    return query
    select e.id, o.id, c.title, o.title, m.id, m.member_no, m.full_name, m.phone,
           e.status, e.created_at
    from public.course_enrollments as e
    join public.course_offerings as o on o.id = e.offering_id
    join public.courses as c on c.id = o.course_id
    join public.members as m on m.id = e.member_id
    where (p_offering_id is null or e.offering_id = p_offering_id)
      and (p_status is null or e.status = p_status)
    order by e.created_at asc
    limit least(greatest(coalesce(p_limit, 50), 1), 200)
    offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

create or replace function public.decide_enrollment(
    p_enrollment_id uuid, p_decision text, p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
    v_enr public.course_enrollments;
begin
    if p_decision not in ('approved', 'rejected') then
        raise exception 'validation_failed: decision must be approved or rejected';
    end if;
    select * into v_enr from public.course_enrollments as e
    where e.id = p_enrollment_id for update;
    if not found then
        raise exception 'validation_failed: enrollment not found';
    end if;
    if v_enr.status <> 'applied' then
        raise exception 'validation_failed: enrollment is already %', v_enr.status;
    end if;
    if v_enr.member_id = v_uid then
        raise exception 'forbidden: a staff member cannot decide their own application';
    end if;

    update public.course_enrollments
    set status = p_decision, decided_by = v_uid, decided_at = clock_timestamp(),
        decision_note = p_note
    where id = p_enrollment_id returning * into v_enr;

    perform public.write_audit(v_uid, 'course.' || p_decision, 'course_enrollments',
        v_enr.id::text, null, to_jsonb(v_enr), null);
    perform public.notify_user(v_enr.member_id, 'course.' || p_decision,
        case when p_decision = 'approved' then 'Course application approved'
             else 'Course application rejected' end,
        p_note, jsonb_build_object('enrollment_id', v_enr.id));
    return jsonb_build_object('enrollment_id', v_enr.id, 'status', v_enr.status);
end;
$$;

create or replace function public.complete_enrollment(
    p_enrollment_id uuid, p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
    v_enr public.course_enrollments;
    v_cert public.certificates;
begin
    select * into v_enr from public.course_enrollments as e
    where e.id = p_enrollment_id for update;
    if not found then
        raise exception 'validation_failed: enrollment not found';
    end if;
    if v_enr.status <> 'approved' then
        raise exception 'validation_failed: only approved enrollments can be completed';
    end if;

    update public.course_enrollments
    set status = 'completed', completed_at = clock_timestamp(),
        decision_note = coalesce(p_note, decision_note)
    where id = p_enrollment_id returning * into v_enr;

    insert into public.certificates (enrollment_id, member_id, issued_by)
    values (v_enr.id, v_enr.member_id, v_uid)
    returning * into v_cert;

    perform public.write_audit(v_uid, 'course.completed', 'course_enrollments',
        v_enr.id::text, null,
        jsonb_build_object('certificate_no', v_cert.certificate_no), null);
    perform public.notify_user(v_enr.member_id, 'course.completed',
        'Course completed', 'Your certificate number is ' || v_cert.certificate_no,
        jsonb_build_object('enrollment_id', v_enr.id,
            'certificate_no', v_cert.certificate_no));
    return jsonb_build_object('enrollment_id', v_enr.id, 'status', v_enr.status,
        'certificate_no', v_cert.certificate_no);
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
              'save_course',
              'set_course_status',
              'save_offering',
              'list_enrollments',
              'decide_enrollment',
              'complete_enrollment'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

commit;
