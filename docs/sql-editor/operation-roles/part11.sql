-- Maida operation roles/authorization deploy part 11
-- Source: supabase/migrations/20261223090200_staff_tasks.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.update_my_staff_task(
    p_task_id uuid,
    p_status text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['support', 'loan_officer', 'admin']::public.app_role[]
    );
    v_task public.staff_tasks;
    v_old text;
    v_reason text;
    v_response jsonb;
begin
    if p_status not in ('open', 'in_progress', 'done', 'cancelled') then
        raise exception 'validation_failed: invalid task status';
    end if;
    select * into v_task
    from public.staff_tasks
    where id = p_task_id and assignee_id = v_uid
    for update;
    if not found then
        raise exception 'forbidden: task is not assigned to you';
    end if;
    v_old := v_task.status;
    if v_old = p_status then
        return public.staff_task_json(v_task);
    end if;
    if not (
        (v_old = 'open' and p_status in ('in_progress', 'cancelled'))
        or (v_old = 'in_progress' and p_status in ('done', 'open'))
        or (v_old = 'done' and p_status = 'in_progress')
        or (v_old = 'cancelled' and p_status = 'open')
    ) then
        raise exception 'conflict: cannot move task from % to %', v_old, p_status;
    end if;

    update public.staff_tasks
    set status = p_status,
        started_at = case
            when p_status = 'in_progress' then coalesce(started_at, clock_timestamp())
            else started_at end,
        completed_at = case
            when p_status = 'done' then clock_timestamp()
            else null end,
        cancelled_at = case
            when p_status = 'cancelled' then clock_timestamp()
            else null end
    where id = p_task_id
    returning * into v_task;

    v_reason := 'status:' || v_old || '->' || p_status;
    v_response := public.staff_task_json(v_task);
    perform public.write_audit(
        v_uid, 'staff.task_status_changed', 'staff_tasks', v_task.id::text,
        jsonb_build_object('status', v_old, 'reason', v_reason),
        v_response, null
    );
    perform public.write_outbox(
        'staff.task_updated',
        jsonb_build_object('task_id', v_task.id, 'assignee_id', v_uid,
            'status', p_status)
    );
    if v_task.created_by is not null and v_task.created_by <> v_uid then
        perform public.notify_user(
            v_task.created_by, 'staff.task_updated', 'Task status updated',
            v_task.title, jsonb_build_object('task_id', v_task.id, 'status', p_status)
        );
    end if;
    return v_response;
end;
$$;

create or replace function public.admin_list_staff_tasks(
    p_limit integer default 100
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_limit integer := least(greatest(coalesce(p_limit, 100), 1), 200);
    v_items jsonb;
begin
    select coalesce(jsonb_agg(public.staff_task_json(
            t, coalesce(sp.display_name, m.full_name, ''),
            coalesce(sp.email, m.email, u.email::text)
        ) order by
        case t.status when 'in_progress' then 0 when 'open' then 1
            when 'done' then 2 else 3 end,
        t.created_at desc), '[]'::jsonb)
    into v_items
    from (
        select * from public.staff_tasks
        order by created_at desc
        limit v_limit
    ) as t
    left join public.staff_profiles as sp on sp.user_id = t.assignee_id
    left join public.members as m on m.id = t.assignee_id
    left join auth.users as u on u.id = t.assignee_id;
    return jsonb_build_object('items', v_items, 'total', jsonb_array_length(v_items));
end;
$$;

commit;
