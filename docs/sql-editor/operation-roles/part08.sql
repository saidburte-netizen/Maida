-- Maida operation roles/authorization deploy part 08
-- Source: supabase/migrations/20261223090200_staff_tasks.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Staff support/loan-officer task queues with admin assignment and audited
-- status transitions. Rows are only readable by the assignee (or via the
-- admin-only listing RPC); every write goes through a role-checked RPC.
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

commit;
