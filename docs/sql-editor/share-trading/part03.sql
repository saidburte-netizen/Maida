-- Maida share trading deploy part 03
-- Source: supabase/migrations/20261227100100_share_trade_schema.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create table if not exists public.share_trade_reviewers (
    user_id uuid primary key references auth.users (id) on delete cascade,
    granted_by uuid references auth.users (id),
    granted_at timestamptz not null default now()
);

create table if not exists public.share_request_messages (
    id uuid primary key default gen_random_uuid(),
    request_id uuid not null
        references public.share_requests (id) on delete restrict,
    sender_id uuid not null references auth.users (id),
    sender_role text not null check (sender_role in ('member', 'staff')),
    body text not null check (length(btrim(body)) between 1 and 2000),
    attachment_path text check (
        attachment_path is null or length(attachment_path) <= 600
    ),
    is_system boolean not null default false,
    created_at timestamptz not null default now(),
    read_at timestamptz
);

create index if not exists share_request_messages_request_idx
    on public.share_request_messages (request_id, created_at, id);

create index if not exists share_request_messages_unread_idx
    on public.share_request_messages (request_id, sender_role)
    where read_at is null;

create or replace function public.share_request_messages_guard()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    if tg_op = 'UPDATE' then
        if new.id = old.id
            and new.request_id = old.request_id
            and new.sender_id = old.sender_id
            and new.sender_role = old.sender_role
            and new.body = old.body
            and new.attachment_path is not distinct from old.attachment_path
            and new.is_system = old.is_system
            and new.created_at = old.created_at
            and old.read_at is null
            and new.read_at is not null
        then
            return new;
        end if;
        raise exception 'forbidden: share request messages are append-only';
    end if;
    raise exception 'forbidden: share request messages are append-only';
end;
$$;

drop trigger if exists share_request_messages_block_update
    on public.share_request_messages;

create trigger share_request_messages_block_update
before update on public.share_request_messages
for each row execute function public.share_request_messages_guard();

drop trigger if exists share_request_messages_block_delete
    on public.share_request_messages;

create trigger share_request_messages_block_delete
before delete on public.share_request_messages
for each row execute function public.share_request_messages_guard();

revoke all on function public.share_request_sync_trade_fields()
    from public, anon, authenticated;

revoke all on function public.share_request_messages_guard()
    from public, anon, authenticated;

-- Operational settings for the trade workflow.
insert into public.app_settings (key, value, description)
values
    ('share_public_name', '"Maida SACCO share"'::jsonb,
        'Public product name shown on the share About panel'),
    ('share_market_open', 'true'::jsonb,
        'Whether members can submit and staff can approve share trades'),
    ('share_approval_limit_etb', '0'::jsonb,
        'Trade amount above which a second staff confirmation is required; 0 means unlimited'),
    ('share_message_rate_limit', '30'::jsonb,
        'Maximum share request chat messages per sender in ten minutes')
on conflict (key) do nothing;

commit;
