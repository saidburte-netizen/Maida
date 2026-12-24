-- Maida operation roles/authorization deploy part 10
-- Source: supabase/migrations/20261223090200_staff_tasks.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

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

commit;
