-- Maida operation roles/authorization deploy part 09
-- Source: supabase/migrations/20261223090200_staff_tasks.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.admin_assign_staff_task(
    p_assignee_id uuid,
    p_queue text,
    p_title text,
    p_description text,
    p_priority text default 'normal',
    p_idempotency_key uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_existing jsonb;
    v_task public.staff_tasks;
    v_name text;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup(p_idempotency_key, 'admin_assign_staff_task');
    if v_existing is not null then
        return v_existing;
    end if;
    if p_queue not in ('general', 'account', 'payments', 'kyc_follow_up', 'loans') then
        raise exception 'validation_failed: invalid task queue';
    end if;
    if p_priority not in ('low', 'normal', 'high', 'urgent') then
        raise exception 'validation_failed: invalid task priority';
    end if;
    if nullif(btrim(p_title), '') is null or length(btrim(p_title)) > 160 then
        raise exception 'validation_failed: task title is required';
    end if;
    if length(coalesce(p_description, '')) > 4000 then
        raise exception 'validation_failed: task description is too long';
    end if;
    if not public.is_active_staff(p_assignee_id)
        or not exists (
            select 1 from public.staff_roles as sr
            where sr.user_id = p_assignee_id
              and sr.role in (
                  'support'::public.app_role,
                  'loan_officer'::public.app_role,
                  'admin'::public.app_role
              )
        ) then
        raise exception 'validation_failed: assignee must be an active support, loan officer or admin account';
    end if;

    insert into public.staff_tasks (
        assignee_id, queue, title, description, priority, idempotency_key, created_by
    ) values (
        p_assignee_id, p_queue, btrim(p_title), nullif(btrim(p_description), ''),
        p_priority, p_idempotency_key, v_uid
    ) returning * into v_task;

    select coalesce(sp.display_name, m.full_name, '')
    into v_name
    from public.staff_roles as sr
    left join public.staff_profiles as sp on sp.user_id = sr.user_id
    left join public.members as m on m.id = sr.user_id
    where sr.user_id = p_assignee_id
    limit 1;

    v_response := public.staff_task_json(v_task, coalesce(v_name, ''));
    perform public.write_audit(
        v_uid, 'staff.task_assigned', 'staff_tasks', v_task.id::text,
        null, v_response, p_idempotency_key
    );
    perform public.write_outbox(
        'staff.task_assigned',
        jsonb_build_object('task_id', v_task.id, 'assignee_id', p_assignee_id,
            'queue', p_queue, 'priority', p_priority)
    );
    perform public.notify_user(
        p_assignee_id, 'staff.task_assigned', 'New task assigned',
        v_task.title, jsonb_build_object('task_id', v_task.id, 'queue', p_queue)
    );
    perform public.idempotency_store(
        p_idempotency_key, 'admin_assign_staff_task', v_response
    );
    return v_response;
end;
$$;

commit;
