-- Maida SACCO · Part 1 of 10: notifications and announcement tables, notify helper, notification RPCs. Needs: core migrations.
-- Safe to re-run.
begin;

create table if not exists public.notifications (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users (id) on delete cascade,
    kind text not null,
    title text not null,
    body text,
    data jsonb not null default '{}'::jsonb,
    read_at timestamptz,
    created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx
    on public.notifications (user_id, created_at desc);
create index if not exists notifications_unread_idx
    on public.notifications (user_id) where read_at is null;

create table if not exists public.announcements (
    id uuid primary key default gen_random_uuid(),
    title text not null check (length(trim(title)) between 1 and 200),
    body text not null check (length(body) between 1 and 5000),
    audience text not null default 'members'
        check (audience in ('members', 'staff', 'all')),
    status text not null default 'draft'
        check (status in ('draft', 'published', 'archived')),
    pinned boolean not null default false,
    published_at timestamptz,
    expires_at timestamptz,
    created_by uuid references auth.users (id),
    updated_by uuid references auth.users (id),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);
create index if not exists announcements_feed_idx
    on public.announcements (status, pinned desc, published_at desc);

drop trigger if exists announcements_set_updated_at on public.announcements;
create trigger announcements_set_updated_at
before update on public.announcements
for each row execute function public.set_updated_at();

create table if not exists public.announcement_reads (
    announcement_id uuid not null references public.announcements (id) on delete cascade,
    user_id uuid not null references auth.users (id) on delete cascade,
    read_at timestamptz not null default now(),
    primary key (announcement_id, user_id)
);

-- Internal helper: not callable by app users.
create or replace function public.notify_user(
    p_user_id uuid,
    p_kind text,
    p_title text,
    p_body text default null,
    p_data jsonb default '{}'::jsonb
)
returns void
language sql
security definer
set search_path = public, pg_temp
as $$
    insert into public.notifications (user_id, kind, title, body, data)
    values (p_user_id, p_kind, p_title, p_body, coalesce(p_data, '{}'::jsonb));
$$;

create or replace function public.list_my_notifications(
    p_unread_only boolean default false,
    p_limit integer default 30
)
returns table (
    id uuid, kind text, title text, body text, data jsonb,
    read_at timestamptz, created_at timestamptz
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
    select n.id, n.kind, n.title, n.body, n.data, n.read_at, n.created_at
    from public.notifications as n
    where n.user_id = v_uid
      and (not p_unread_only or n.read_at is null)
    order by n.created_at desc
    limit least(greatest(coalesce(p_limit, 30), 1), 100);
end;
$$;

create or replace function public.mark_notification_read(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    update public.notifications
    set read_at = coalesce(read_at, clock_timestamp())
    where id = p_id and user_id = v_uid;
    return jsonb_build_object('id', p_id, 'read', true);
end;
$$;

create or replace function public.mark_all_notifications_read()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_count integer;
begin
    update public.notifications
    set read_at = clock_timestamp()
    where user_id = v_uid and read_at is null;
    get diagnostics v_count = row_count;
    return jsonb_build_object('marked', v_count);
end;
$$;

alter table public.notifications enable row level security;
alter table public.announcements enable row level security;
alter table public.announcement_reads enable row level security;

drop policy if exists notifications_select_own on public.notifications;
create policy notifications_select_own on public.notifications
for select to authenticated using (user_id = auth.uid());

revoke all on public.notifications, public.announcements,
    public.announcement_reads from anon, authenticated;
grant select on public.notifications to authenticated;

revoke all on function public.notify_user(uuid, text, text, text, jsonb)
    from public, anon, authenticated;
grant execute on function public.notify_user(uuid, text, text, text, jsonb)
    to service_role;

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
              'list_my_notifications',
              'mark_notification_read',
              'mark_all_notifications_read'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

do $$
begin
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
       and not exists (
           select 1 from pg_publication_tables
           where pubname = 'supabase_realtime' and schemaname = 'public'
             and tablename = 'notifications') then
        alter publication supabase_realtime add table public.notifications;
    end if;
end
$$;

commit;
