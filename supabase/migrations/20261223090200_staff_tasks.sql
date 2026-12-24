-- Staff support/loan-officer task queues with admin assignment and audited
-- status transitions. Rows are only readable by the assignee (or via the
-- admin-only listing RPC); every write goes through a role-checked RPC.

begin;

create table if not exists public.staff_tasks (
    id uuid primary key default gen_random_uuid(),
    assignee_id uuid not null references auth.users (id) on delete cascade,
    queue text not null check (queue in (
        'general', 'account', 'payments', 'kyc_follow_up', 'loans'
    )),
    title text not null check (length(btrim(title)) between 2 and 160),
    description text check (description is null or length(description) <= 4000),
    priority text not null default 'normal'
        check (priority in ('low', 'normal', 'high', 'urgent')),
    status text not null default 'open'
        check (status in ('open', 'in_progress', 'done', 'cancelled')),
    idempotency_key uuid unique,
    created_by uuid references auth.users (id),
    started_at timestamptz,
    completed_at timestamptz,
    cancelled_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index if not exists staff_tasks_assignee_idx
    on public.staff_tasks (assignee_id, status, queue, created_at desc);
create index if not exists staff_tasks_admin_idx
    on public.staff_tasks (status, created_at desc);

drop trigger if exists staff_tasks_set_updated_at on public.staff_tasks;
create trigger staff_tasks_set_updated_at
before update on public.staff_tasks
for each row execute function public.set_updated_at();

alter table public.staff_tasks enable row level security;
revoke all on public.staff_tasks from public, anon, authenticated;
grant select on public.staff_tasks to authenticated;
grant all on public.staff_tasks to service_role;

drop policy if exists staff_tasks_read_own on public.staff_tasks;
create policy staff_tasks_read_own on public.staff_tasks
for select to authenticated using (assignee_id = auth.uid());

create or replace function public.staff_task_json(
    p_task public.staff_tasks,
    p_assignee_name text default null,
    p_assignee_email text default null
)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
    select jsonb_build_object(
        'id', p_task.id,
        'assignee_id', p_task.assignee_id,
        'assignee_name', p_assignee_name,
        'assignee_email', p_assignee_email,
        'queue', p_task.queue,
        'title', p_task.title,
        'description', p_task.description,
        'priority', p_task.priority,
        'status', p_task.status,
        'started_at', case when p_task.started_at is null then null
            else public.iso_utc(p_task.started_at) end,
        'completed_at', case when p_task.completed_at is null then null
            else public.iso_utc(p_task.completed_at) end,
        'created_at', case when p_task.created_at is null then null
            else public.iso_utc(p_task.created_at) end,
        'updated_at', case when p_task.updated_at is null then null
            else public.iso_utc(p_task.updated_at) end
    );
$$;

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

create or replace function public.list_my_staff_tasks(
    p_queue text default null,
    p_status text default null,
    p_limit integer default 100
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['support', 'loan_officer', 'admin']::public.app_role[]
    );
    v_limit integer := least(greatest(coalesce(p_limit, 100), 1), 200);
    v_items jsonb;
    v_queue_counts jsonb;
    v_status_counts jsonb;
begin
    if p_queue is not null and p_queue not in (
        'general', 'account', 'payments', 'kyc_follow_up', 'loans'
    ) then
        raise exception 'validation_failed: invalid task queue';
    end if;
    if p_status is not null and p_status not in (
        'open', 'in_progress', 'done', 'cancelled'
    ) then
        raise exception 'validation_failed: invalid task status';
    end if;

    select coalesce(jsonb_agg(public.staff_task_json(t) order by
        case t.status when 'in_progress' then 0 when 'open' then 1
            when 'done' then 2 else 3 end,
        case t.priority when 'urgent' then 0 when 'high' then 1
            when 'normal' then 2 else 3 end,
        t.created_at desc), '[]'::jsonb)
    into v_items
    from (
        select *
        from public.staff_tasks
        where assignee_id = v_uid
          and (p_queue is null or queue = p_queue)
          and (p_status is null or status = p_status)
        order by created_at desc
        limit v_limit
    ) as t;

    select coalesce(jsonb_object_agg(q.queue, q.count), '{}'::jsonb)
    into v_queue_counts
    from (
        select queues.queue,
               (select count(*) from public.staff_tasks as t
                where t.assignee_id = v_uid and t.queue = queues.queue
                  and t.status in ('open', 'in_progress')) as count
        from (values ('general'), ('account'), ('payments'),
                     ('kyc_follow_up'), ('loans')) as queues(queue)
    ) as q;

    select coalesce(jsonb_object_agg(s.status, s.count), '{}'::jsonb)
    into v_status_counts
    from (
        select statuses.status,
               (select count(*) from public.staff_tasks as t
                where t.assignee_id = v_uid and t.status = statuses.status) as count
        from (values ('open'), ('in_progress'), ('done'), ('cancelled'))
             as statuses(status)
    ) as s;

    return jsonb_build_object(
        'items', v_items,
        'queue_counts', v_queue_counts,
        'status_counts', v_status_counts,
        'total', jsonb_array_length(v_items)
    );
end;
$$;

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
