-- Maida share trading deploy part 02
-- Source: supabase/migrations/20261227100100_share_trade_schema.sql
-- Run parts in numeric order in the Supabase SQL Editor.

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

commit;
