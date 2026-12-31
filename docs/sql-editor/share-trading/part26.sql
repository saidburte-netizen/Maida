-- Maida share trading deploy part 26
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.approve_share_request(
    p_request_id uuid,
    p_idempotency_key uuid,
    p_payment_reference text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_existing jsonb;
    v_state public.share_state;
    v_before_state jsonb := '{}'::jsonb;
    v_request public.share_requests;
    v_before_request jsonb := '{}'::jsonb;
    v_member public.members;
    v_holding public.member_holdings;
    v_price numeric(18, 2);
    v_amount numeric(18, 2);
    v_payment_ref text;
    v_limit_text text;
    v_limit numeric;
    v_receipt text;
    v_share_ledger public.share_ledger;
    v_cash_ledger public.cash_ledger;
    v_new_state public.share_state;
    v_response jsonb;
    v_body text;
    v_event_type text;
    v_action text;
begin
    v_existing := public.idempotency_lookup(
        p_idempotency_key, 'approve_share_request'
    );
    if v_existing is not null then
        return v_existing;
    end if;

    if not public.setting_boolean('share_market_open', true) then
        raise exception 'market_closed: share trading is currently closed';
    end if;

    select * into v_state from public.share_state where id = 1 for update;
    if not found then
        raise exception 'server_error: share state missing';
    end if;
    v_before_state := to_jsonb(v_state);

    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status = 'completed' then
        raise exception 'conflict: request is already completed';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;

    select * into v_member from public.members where id = v_request.member_id;
    if not found or v_member.status <> 'verified' then
        raise exception 'not_verified: member must be verified before a trade is approved';
    end if;

    v_price := case
        when v_state.sold_shares = 0 then v_state.offer_price
        else v_state.current_share_value
    end;
    if v_price is null or v_price <= 0 then
        raise exception 'server_error: live share price is unavailable';
    end if;
    v_amount := round(v_request.shares_requested * v_price, 2);

    select (s.value #>> '{}') into v_limit_text
    from public.app_settings as s
    where s.key = 'share_approval_limit_etb';
    if not found then
        raise exception 'server_error: share approval limit setting is missing';
    end if;
    v_limit := coalesce(nullif(v_limit_text, '')::numeric, 0);
    if v_limit > 0 and v_amount > v_limit then
        if v_request.second_confirmed_by is null
            or v_request.second_confirmed_by = v_uid
        then
            raise exception 'second_confirmation_required: approval above ETB % needs confirmation by a second staff member',
                public.format_money(v_limit);
        end if;
    end if;

    v_payment_ref := coalesce(
        nullif(btrim(coalesce(p_payment_reference, '')), ''),
        nullif(btrim(coalesce(v_request.payment_reference, '')), ''),
        nullif(btrim(coalesce(v_request.payment_ref, '')), '')
    );
    if v_request.type = 'buy' then
        if v_payment_ref is null then
            raise exception 'validation_failed: payment reference is required to approve a buy request';
        end if;
        if v_state.sold_shares = 0 and v_state.pooled_cash <> 0 then
            raise exception 'validation_failed: pooled cash is % with no shares sold; clear it first',
                v_state.pooled_cash;
        end if;
        if v_request.shares_requested
            > v_state.authorized_shares - v_state.sold_shares
        then
            raise exception 'insufficient_remaining_shares: requested % but only % remain',
                v_request.shares_requested,
                v_state.authorized_shares - v_state.sold_shares;
        end if;
    else
        if v_payment_ref is null then
            v_payment_ref := 'SALE-' || upper(
                substr(replace(v_request.id::text, '-', ''), 1, 12)
            );
        end if;
        select * into v_holding
        from public.member_holdings as h
        where h.member_id = v_request.member_id
        for update;
        if not found or v_holding.shares < v_request.shares_requested then
            raise exception 'insufficient_shares: member holds % shares but % requested',
                coalesce(v_holding.shares, 0), v_request.shares_requested;
        end if;
        if v_state.pooled_cash < v_amount then
            raise exception 'insufficient_cash: redemption needs % but pooled cash is %',
                v_amount, v_state.pooled_cash;
        end if;
    end if;

    v_before_request := to_jsonb(v_request);
    v_receipt := 'SHR-'
        || to_char(clock_timestamp() at time zone 'UTC', 'YYYYMMDD')
        || '-' || upper(substr(replace(v_request.id::text, '-', ''), 1, 12));

    if v_request.type = 'buy' then
        insert into public.share_ledger (
            member_id, kind, shares, price_per_share, amount,
            ref_request_id, idempotency_key, created_by
        )
        values (
            v_request.member_id, 'issue', v_request.shares_requested,
            v_price, v_amount, v_request.id, p_idempotency_key, v_uid
        )
        returning * into v_share_ledger;

        insert into public.cash_ledger (
            direction, category, amount, memo, payment_ref,
            ref_share_ledger_id, idempotency_key, created_by
        )
        values (
            'in', 'share_purchase', v_amount,
            'Trade request purchase ' || v_request.id::text,
            v_payment_ref, v_share_ledger.id, p_idempotency_key, v_uid
        )
        returning * into v_cash_ledger;

        insert into public.member_holdings (member_id, shares)
        values (v_request.member_id, v_request.shares_requested)
        on conflict (member_id) do update
        set
            shares = public.member_holdings.shares + excluded.shares,
            updated_at = clock_timestamp();

        update public.share_state
        set
            sold_shares = sold_shares + v_request.shares_requested,
            sold_value = sold_value + v_amount,
            pooled_cash = pooled_cash + v_amount
        where id = 1;
        v_event_type := 'share.issued';
        v_action := 'share.request_buy_approved';
    else
        insert into public.share_ledger (
            member_id, kind, shares, price_per_share, amount,
            ref_request_id, idempotency_key, created_by
        )
        values (
            v_request.member_id, 'redeem', -v_request.shares_requested,
            v_price, -v_amount, v_request.id, p_idempotency_key, v_uid
        )
        returning * into v_share_ledger;

        insert into public.cash_ledger (
            direction, category, amount, memo, payment_ref,
            ref_share_ledger_id, idempotency_key, created_by
        )
        values (
            'out', 'share_redemption', v_amount,
            'Trade request redemption ' || v_request.id::text,
            v_payment_ref, v_share_ledger.id, p_idempotency_key, v_uid
        )
        returning * into v_cash_ledger;

        update public.member_holdings
        set
            shares = shares - v_request.shares_requested,
            updated_at = clock_timestamp()
        where member_id = v_request.member_id;

        update public.share_state
        set
            sold_shares = sold_shares - v_request.shares_requested,
            sold_value = sold_value - v_amount,
            pooled_cash = pooled_cash - v_amount
        where id = 1;
        v_event_type := 'share.redeemed';
        v_action := 'share.request_sell_approved';
    end if;

    perform public.write_outbox(
        'cash.posted',
        jsonb_build_object(
            'cash_ledger_id', v_cash_ledger.id,
            'direction', v_cash_ledger.direction,
            'category', v_cash_ledger.category,
            'amount', public.format_money(v_cash_ledger.amount),
            'payment_ref', v_cash_ledger.payment_ref,
            'share_ledger_id', v_share_ledger.id,
            'request_id', v_request.id,
            'posted_at', public.iso_utc(v_cash_ledger.created_at)
        )
    );

    update public.share_requests
    set
        status = 'completed'::public.request_status,
        approved_price = v_price,
        approved_amount = v_amount,
        approved_by = v_uid,
        approved_at = clock_timestamp(),
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        completed_at = clock_timestamp(),
        assigned_to = coalesce(assigned_to, v_uid),
        payment_reference = v_payment_ref,
        payment_ref = v_payment_ref,
        cash_received = case when type = 'buy' then v_amount else null end,
        share_ledger_id = v_share_ledger.id,
        cash_ledger_id = v_cash_ledger.id,
        receipt_number = v_receipt
    where id = p_request_id
    returning * into v_request;

    v_new_state := public.apply_state_change(
        v_uid,
        v_action,
        'share_requests',
        v_request.id::text,
        jsonb_build_object(
            'request', v_before_request,
            'state', v_before_state
        ),
        jsonb_build_object(
            'request', to_jsonb(v_request),
            'share_ledger_id', v_share_ledger.id,
            'cash_ledger_id', v_cash_ledger.id
        ),
        v_request.id,
        v_event_type,
        jsonb_build_object(
            'request_id', v_request.id,
            'receipt_number', v_receipt,
            'member_id', v_request.member_id,
            'member_no', v_member.member_no,
            'type', v_request.type,
            'share_ledger_id', v_share_ledger.id,
            'shares', v_request.shares_requested,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount),
            'payment_reference', v_payment_ref,
            'completed_at', public.iso_utc(v_request.completed_at)
        )
    );

    v_body := format(
        'Request completed: %s shares at final price ETB %s = ETB %s. Receipt %s. Payment reference: %s.',
        v_request.shares_requested, public.format_money(v_price),
        public.format_money(v_amount), v_receipt, v_payment_ref
    );
    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'staff', v_body
    );
    perform public.notify_user(
        v_request.member_id,
        'share.request_completed',
        case when v_request.type = 'buy'
            then 'Share purchase completed' else 'Share sale completed' end,
        v_body,
        jsonb_build_object(
            'request_id', v_request.id,
            'type', v_request.type,
            'status', 'completed',
            'receipt_number', v_receipt,
            'shares', v_request.shares_requested,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount)
        )
    );
    perform public.write_outbox(
        'share.request_completed',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_request.member_id,
            'type', v_request.type,
            'status', 'completed',
            'receipt_number', v_receipt,
            'shares', v_request.shares_requested,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount),
            'version', v_new_state.version
        )
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'request', public.share_trade_request_json(v_request),
        'type', v_request.type,
        'status', 'completed',
        'receipt_number', v_receipt,
        'shares', v_request.shares_requested,
        'price_per_share', public.format_money(v_price),
        'amount', public.format_money(v_amount),
        'payment_reference', v_payment_ref,
        'share_ledger_id', v_share_ledger.id,
        'cash_ledger_id', v_cash_ledger.id,
        'version', v_new_state.version,
        'completed_at', public.iso_utc(v_request.completed_at),
        'member_id', v_request.member_id
    );
    perform public.idempotency_store(
        p_idempotency_key, 'approve_share_request', v_response
    );
    return v_response;
end;
$$;

commit;
