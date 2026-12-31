-- Share trading workflow: extend the legacy request table additively so the
-- original purchase contract keeps working, add reviewer grants, append-only
-- chat messages and the private attachment bucket. Safe to re-run.

begin;

alter table public.share_requests
    add column if not exists type text check (type in ('buy', 'sell'));

alter table public.share_requests
    add column if not exists shares_requested bigint
        check (shares_requested is null or shares_requested > 0);

alter table public.share_requests
    add column if not exists quoted_price numeric(18, 2)
        check (quoted_price is null or quoted_price > 0);

alter table public.share_requests
    add column if not exists assigned_to uuid references auth.users (id);

alter table public.share_requests
    add column if not exists payment_reference text;

alter table public.share_requests
    add column if not exists completed_at timestamptz;

alter table public.share_requests
    add column if not exists cancelled_at timestamptz;

alter table public.share_requests
    add column if not exists approved_by uuid references auth.users (id);

alter table public.share_requests
    add column if not exists approved_at timestamptz;

alter table public.share_requests
    add column if not exists approved_price numeric(18, 2)
        check (approved_price is null or approved_price > 0);

alter table public.share_requests
    add column if not exists approved_amount numeric(18, 2)
        check (approved_amount is null or approved_amount > 0);

alter table public.share_requests
    add column if not exists second_confirmed_by uuid references auth.users (id);

alter table public.share_requests
    add column if not exists second_confirmed_at timestamptz;

alter table public.share_requests
    add column if not exists receipt_number text;

create unique index if not exists share_requests_receipt_idx
    on public.share_requests (receipt_number)
    where receipt_number is not null;

create unique index if not exists share_requests_one_active_trade_idx
    on public.share_requests (member_id, type)
    where status in ('open', 'in_review') and type in ('buy', 'sell');

create index if not exists share_requests_assigned_idx
    on public.share_requests (assigned_to, status, created_at desc)
    where type in ('buy', 'sell');

create index if not exists share_requests_trade_status_idx
    on public.share_requests (status, created_at desc)
    where type in ('buy', 'sell');

create or replace function public.share_request_sync_trade_fields()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    if new.type is null then
        new.type := case new.kind
            when 'purchase' then 'buy'
            else 'sell'
        end;
    end if;
    if new.shares_requested is null then
        new.shares_requested := new.shares;
    end if;
    if new.quoted_price is null then
        new.quoted_price := new.price_per_share;
    end if;
    if new.payment_reference is null and new.payment_ref is not null then
        new.payment_reference := new.payment_ref;
    elsif new.payment_ref is null and new.payment_reference is not null then
        new.payment_ref := new.payment_reference;
    end if;
    return new;
end;
$$;

drop trigger if exists share_requests_sync_trade_fields on public.share_requests;
create trigger share_requests_sync_trade_fields
before insert or update on public.share_requests
for each row execute function public.share_request_sync_trade_fields();

update public.share_requests
set
    type = coalesce(
        type,
        case kind when 'purchase' then 'buy' else 'sell' end
    ),
    shares_requested = coalesce(shares_requested, shares),
    quoted_price = coalesce(quoted_price, price_per_share),
    payment_reference = coalesce(payment_reference, payment_ref)
where type is null
   or shares_requested is null
   or quoted_price is null
   or (payment_reference is null and payment_ref is not null);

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

-- Reviewer eligibility: admins and cashiers by role, or any active staff
-- member explicitly granted review access by an admin.
create or replace function public.is_share_trade_reviewer(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select public.is_active_staff(p_user_id)
        and (
            exists (
                select 1
                from public.staff_roles as sr
                where sr.user_id = p_user_id
                  and sr.role in ('admin'::public.app_role, 'cashier'::public.app_role)
            )
            or exists (
                select 1
                from public.share_trade_reviewers as r
                where r.user_id = p_user_id
            )
        );
$$;

create or replace function public.can_access_share_request(
    p_request_id uuid,
    p_user_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.share_requests as r
        where r.id = p_request_id
          and (
              r.member_id = p_user_id
              or public.is_share_trade_reviewer(p_user_id)
              or (
                  r.assigned_to = p_user_id
                  and public.is_active_staff(p_user_id)
              )
          )
    );
$$;

create or replace function public.share_request_id_from_path(p_name text)
returns uuid
language plpgsql
immutable
security definer
set search_path = public, storage, pg_temp
as $$
declare
    v_first text;
begin
    if p_name is null then
        return null;
    end if;
    v_first := (storage.foldername(p_name))[1];
    if v_first is null
        or v_first !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    then
        return null;
    end if;
    return v_first::uuid;
exception
    when others then
        return null;
end;
$$;

alter table public.share_trade_reviewers enable row level security;
alter table public.share_request_messages enable row level security;

revoke all on public.share_trade_reviewers, public.share_request_messages
    from anon, authenticated;
grant select on public.share_trade_reviewers, public.share_request_messages
    to authenticated;
grant all on public.share_trade_reviewers, public.share_request_messages
    to service_role;

drop policy if exists share_trade_reviewers_select on public.share_trade_reviewers;
create policy share_trade_reviewers_select on public.share_trade_reviewers
for select to authenticated
using (user_id = auth.uid() or public.has_role('admin'::public.app_role));

drop policy if exists share_requests_trade_reviewer_select on public.share_requests;
create policy share_requests_trade_reviewer_select on public.share_requests
for select to authenticated
using (public.can_access_share_request(id, auth.uid()));

drop policy if exists share_requests_trade_restrict on public.share_requests;
create policy share_requests_trade_restrict on public.share_requests
as restrictive for select to authenticated
using (
    type is null
    or type not in ('buy', 'sell')
    or status in ('pending', 'confirmed', 'expired')
    or public.can_access_share_request(id, auth.uid())
);

drop policy if exists share_request_messages_select on public.share_request_messages;
create policy share_request_messages_select on public.share_request_messages
for select to authenticated
using (public.can_access_share_request(request_id, auth.uid()));

do $$
begin
    if to_regclass('storage.buckets') is not null then
        insert into storage.buckets (
            id, name, public, file_size_limit, allowed_mime_types
        )
        values (
            'share-request-attachments',
            'share-request-attachments',
            false,
            8388608,
            array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
        )
        on conflict (id) do update
        set public = false,
            file_size_limit = excluded.file_size_limit,
            allowed_mime_types = excluded.allowed_mime_types;
    end if;

    if to_regclass('storage.objects') is not null then
        execute 'drop policy if exists share_request_attachments_read on storage.objects';
        execute $policy$
            create policy share_request_attachments_read on storage.objects
            for select to authenticated
            using (
                bucket_id = 'share-request-attachments'
                and public.can_access_share_request(
                    public.share_request_id_from_path(name), auth.uid()
                )
            )
        $policy$;

        execute 'drop policy if exists share_request_attachments_insert on storage.objects';
        execute $policy$
            create policy share_request_attachments_insert on storage.objects
            for insert to authenticated
            with check (
                bucket_id = 'share-request-attachments'
                and public.can_access_share_request(
                    public.share_request_id_from_path(name), auth.uid()
                )
            )
        $policy$;
    end if;
end
$$;

do $$
declare
    v_table text;
begin
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
        foreach v_table in array array['share_requests', 'share_request_messages'] loop
            if not exists (
                select 1
                from pg_publication_tables
                where pubname = 'supabase_realtime'
                  and schemaname = 'public'
                  and tablename = v_table
            ) then
                execute format(
                    'alter publication supabase_realtime add table public.%I',
                    v_table
                );
            end if;
        end loop;
    end if;
end
$$;

commit;
