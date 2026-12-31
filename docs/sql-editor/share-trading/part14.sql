-- Maida share trading deploy part 14
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.require_share_trade_reviewer()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.is_share_trade_reviewer(v_uid) then
        raise exception 'forbidden: share trade reviewer role is required';
    end if;
    return v_uid;
end;
$$;

create or replace function public.share_trade_request_json(
    p_request public.share_requests,
    p_unread integer default 0,
    p_member_name text default null,
    p_member_no text default null,
    p_assigned_name text default null
)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
    select jsonb_build_object(
        'id', p_request.id,
        'type', p_request.type,
        'request_type', p_request.type,
        'shares_requested', coalesce(p_request.shares_requested, p_request.shares),
        'shares', p_request.shares,
        'quoted_price', public.format_money(
            coalesce(p_request.quoted_price, p_request.price_per_share)
        ),
        'price_per_share', public.format_money(p_request.price_per_share),
        'amount', public.format_money(p_request.amount),
        'status', p_request.status,
        'assigned_to', p_request.assigned_to,
        'assigned_name', p_assigned_name,
        'member_id', p_request.member_id,
        'member_name', p_member_name,
        'member_no', p_member_no,
        'payment_reference', p_request.payment_reference,
        'rejection_reason', p_request.rejection_reason,
        'idempotency_key', p_request.idempotency_key,
        'approved_price', case
            when p_request.approved_price is null then null
            else public.format_money(p_request.approved_price) end,
        'approved_amount', case
            when p_request.approved_amount is null then null
            else public.format_money(p_request.approved_amount) end,
        'approved_by', p_request.approved_by,
        'approved_at', case when p_request.approved_at is null then null
            else public.iso_utc(p_request.approved_at) end,
        'second_confirmed_by', p_request.second_confirmed_by,
        'second_confirmed_at', case
            when p_request.second_confirmed_at is null then null
            else public.iso_utc(p_request.second_confirmed_at) end,
        'share_ledger_id', p_request.share_ledger_id,
        'cash_ledger_id', p_request.cash_ledger_id,
        'receipt_number', p_request.receipt_number,
        'reviewed_by', p_request.reviewed_by,
        'reviewed_at', case when p_request.reviewed_at is null then null
            else public.iso_utc(p_request.reviewed_at) end,
        'completed_at', case when p_request.completed_at is null then null
            else public.iso_utc(p_request.completed_at) end,
        'cancelled_at', case when p_request.cancelled_at is null then null
            else public.iso_utc(p_request.cancelled_at) end,
        'created_at', public.iso_utc(p_request.created_at),
        'updated_at', public.iso_utc(p_request.updated_at),
        'unread_count', coalesce(p_unread, 0)
    );
$$;

create or replace function public.add_share_request_system_message(
    p_request_id uuid,
    p_sender_id uuid,
    p_sender_role text,
    p_body text
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_id uuid;
begin
    insert into public.share_request_messages (
        request_id, sender_id, sender_role, body, is_system, read_at
    )
    values (
        p_request_id, p_sender_id, p_sender_role,
        left(coalesce(nullif(btrim(p_body), ''), 'Status updated'), 2000),
        true,
        clock_timestamp()
    )
    returning id into v_id;
    return v_id;
end;
$$;

commit;
