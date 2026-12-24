-- Maida operation roles/authorization deploy part 12
-- Source: supabase/migrations/20261223090200_staff_tasks.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.admin_cancel_staff_task(p_task_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_task public.staff_tasks;
    v_old text;
    v_response jsonb;
begin
    select * into v_task from public.staff_tasks
    where id = p_task_id for update;
    if not found then
        raise exception 'validation_failed: task not found';
    end if;
    v_old := v_task.status;
    if v_old not in ('open', 'in_progress') then
        raise exception 'conflict: only open tasks can be cancelled';
    end if;
    update public.staff_tasks
    set status = 'cancelled', cancelled_at = clock_timestamp()
    where id = p_task_id
    returning * into v_task;
    v_response := public.staff_task_json(v_task);
    perform public.write_audit(
        v_uid, 'staff.task_cancelled', 'staff_tasks', v_task.id::text,
        jsonb_build_object('status', v_old), v_response, null
    );
    perform public.write_outbox(
        'staff.task_updated',
        jsonb_build_object('task_id', v_task.id, 'assignee_id', v_task.assignee_id,
            'status', 'cancelled')
    );
    return v_response;
end;
$$;

revoke all on function public.staff_task_json(public.staff_tasks, text, text)
    from public, anon, authenticated;

revoke all on function public.admin_assign_staff_task(uuid, text, text, text, text, uuid)
    from public, anon;

revoke all on function public.list_my_staff_tasks(text, text, integer)
    from public, anon;

revoke all on function public.update_my_staff_task(uuid, text)
    from public, anon;

revoke all on function public.admin_list_staff_tasks(integer)
    from public, anon;

revoke all on function public.admin_cancel_staff_task(uuid)
    from public, anon;

grant execute on function public.admin_assign_staff_task(uuid, text, text, text, text, uuid)
    to authenticated, service_role;

grant execute on function public.list_my_staff_tasks(text, text, integer)
    to authenticated, service_role;

grant execute on function public.update_my_staff_task(uuid, text)
    to authenticated, service_role;

grant execute on function public.admin_list_staff_tasks(integer)
    to authenticated, service_role;

grant execute on function public.admin_cancel_staff_task(uuid)
    to authenticated, service_role;

commit;
