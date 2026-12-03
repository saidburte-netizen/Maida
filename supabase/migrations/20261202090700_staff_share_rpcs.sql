-- Maida SACCO: staff share and cash operations.
-- Rollback plan: docs/ROLLBACK.md#20261202090700.

begin;

create or replace function public.list_pending_requests()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_result jsonb;
begin
    perform public.require_staff(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    );

    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'request_id', r.id,
                    'kind', r.kind,
                    'member_id', r.member_id,
                    'member_no', m.member_no,
                    'full_name', m.full_name,
                    'phone', m.phone,
                    'shares', r.shares,
                    'price_per_share', public.format_money(r.price_per_share),
                    'amount', public.format_money(r.amount),
                    'status', r.status,
                    'created_at', public.iso_utc(r.created_at)
                )
                order by r.created_at asc
            ),
            '[]'::jsonb
        )
    )
    into v_result
    from public.share_requests as r
    join public.members as m on m.id = r.member_id
    where r.status = 'pending' and r.kind = 'purchase';

    return v_result;
end;
$$;

create or replace function public.confirm_share_purchase(
    p_request_id uuid,
    p_cash_received numeric,
    p_payment_ref text,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'treasurer', 'admin']::public.app_role[]
    );
    v_existing jsonb;
    v_state public.share_state;
    v_before_state jsonb;
    v_request public.share_requests;
    v_before_request jsonb;
    v_member public.members;
    v_amount numeric(18, 2);
    v_share_ledger public.share_ledger;
    v_cash_ledger public.cash_ledger;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup(p_idempotency_key, 'confirm_share_purchase');
    if v_existing is not null then
        return v_existing;
    end if;

    if nullif(btrim(p_payment_ref), '') is null then
        raise exception 'validation_failed: payment reference is required';
    end if;
    if p_cash_received is null or p_cash_received <= 0 then
        raise exception 'validation_failed: cash received must be positive';
    end if;

    select * into v_state
    from public.share_state as s
    where s.id = 1
    for update;

    v_before_state := to_jsonb(v_state);

    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;

    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.kind <> 'purchase' then
        raise exception 'validation_failed: request is not a purchase';
    end if;
    if v_request.status <> 'pending' then
        raise exception 'validation_failed: request is already %', v_request.status;
    end if;

    select * into v_member
    from public.members as m
    where m.id = v_request.member_id;

    if not found or v_member.status <> 'verified' then
        raise exception 'not_verified: member must be verified before shares are issued';
    end if;

    if v_request.shares > v_state.authorized_shares - v_state.sold_shares then
        raise exception 'insufficient_remaining_shares: requested % but only % remain',
            v_request.shares, v_state.authorized_shares - v_state.sold_shares;
    end if;

    v_amount := round(v_request.shares * v_state.offer_price, 2);

    if p_cash_received < v_amount then
        raise exception 'insufficient_cash: cash received % is less than amount due %',
            p_cash_received, v_amount;
    end if;
    if p_cash_received > v_amount then
        raise exception 'validation_failed: cash received % exceeds amount due %',
            p_cash_received, v_amount;
    end if;

    v_before_request := to_jsonb(v_request);

    insert into public.share_ledger (
        member_id,
        kind,
        shares,
        price_per_share,
        amount,
        ref_request_id,
        idempotency_key,
        created_by
    )
    values (
        v_request.member_id,
        'issue',
        v_request.shares,
        v_state.offer_price,
        v_amount,
        v_request.id,
        p_idempotency_key,
        v_uid
    )
    returning * into v_share_ledger;

    insert into public.cash_ledger (
        direction,
        category,
        amount,
        memo,
        payment_ref,
        ref_share_ledger_id,
        idempotency_key,
        created_by
    )
    values (
        'in',
        'share_purchase',
        v_amount,
        'Share purchase ' || v_request.id::text,
        btrim(p_payment_ref),
        v_share_ledger.id,
        p_idempotency_key,
        v_uid
    )
    returning * into v_cash_ledger;

    insert into public.member_holdings (member_id, shares)
    values (v_request.member_id, v_request.shares)
    on conflict (member_id) do update
    set shares = public.member_holdings.shares + excluded.shares;

    update public.member_holdings
    set updated_at = clock_timestamp()
    where member_id = v_request.member_id;

    update public.share_requests
    set
        status = 'confirmed',
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        cash_received = p_cash_received,
        payment_ref = btrim(p_payment_ref),
        share_ledger_id = v_share_ledger.id,
        cash_ledger_id = v_cash_ledger.id
    where id = v_request.id
    returning * into v_request;

    update public.share_state
    set
        sold_shares = sold_shares + v_share_ledger.shares,
        sold_value = sold_value + v_share_ledger.amount,
        pooled_cash = pooled_cash + v_cash_ledger.amount
    where id = 1;

    perform public.write_outbox(
        'cash.posted',
        jsonb_build_object(
            'cash_ledger_id', v_cash_ledger.id,
            'direction', v_cash_ledger.direction,
            'category', v_cash_ledger.category,
            'amount', public.format_money(v_cash_ledger.amount),
            'payment_ref', v_cash_ledger.payment_ref,
            'share_ledger_id', v_share_ledger.id,
            'posted_at', public.iso_utc(v_cash_ledger.created_at)
        )
    );

    perform public.commit_state_change(
        v_uid,
        'share.purchase_confirmed',
        'share_requests',
        v_request.id::text,
        jsonb_build_object('request', v_before_request, 'state', v_before_state),
        jsonb_build_object(
            'request', to_jsonb(v_request),
            'share_ledger_id', v_share_ledger.id,
            'cash_ledger_id', v_cash_ledger.id
        ),
        p_idempotency_key,
        'share.issued',
        jsonb_build_object(
            'member_id', v_request.member_id,
            'member_no', v_member.member_no,
            'request_id', v_request.id,
            'share_ledger_id', v_share_ledger.id,
            'shares', v_share_ledger.shares,
            'price_per_share', public.format_money(v_share_ledger.price_per_share),
            'amount', public.format_money(v_share_ledger.amount),
            'issued_at', public.iso_utc(v_share_ledger.created_at)
        )
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'status', v_request.status,
        'share_ledger_id', v_share_ledger.id,
        'cash_ledger_id', v_cash_ledger.id,
        'shares', v_share_ledger.shares,
        'price_per_share', public.format_money(v_share_ledger.price_per_share),
        'amount', public.format_money(v_share_ledger.amount),
        'version', (select s.version from public.share_state as s where s.id = 1),
        'confirmed_at', public.iso_utc(v_request.reviewed_at)
    );

    perform public.idempotency_store(p_idempotency_key, 'confirm_share_purchase', v_response);
    return v_response;
end;
$$;

create or replace function public.reject_share_request(
    p_request_id uuid,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'treasurer', 'admin']::public.app_role[]
    );
    v_request public.share_requests;
    v_before jsonb;
    v_response jsonb;
begin
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: rejection reason is required';
    end if;

    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;

    if not found then
        raise exception 'validation_failed: share request not found';
    end if;

    if v_request.status = 'rejected' then
        return jsonb_build_object(
            'request_id', v_request.id,
            'status', v_request.status,
            'reason', v_request.rejection_reason,
            'rejected_at', public.iso_utc(v_request.reviewed_at)
        );
    end if;
    if v_request.status <> 'pending' then
        raise exception 'validation_failed: request is already %', v_request.status;
    end if;

    v_before := to_jsonb(v_request);

    update public.share_requests
    set
        status = 'rejected',
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        rejection_reason = btrim(p_reason)
    where id = p_request_id
    returning * into v_request;

    perform public.write_audit(
        v_uid,
        'share.request_rejected',
        'share_requests',
        v_request.id::text,
        v_before,
        to_jsonb(v_request),
        null
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'status', v_request.status,
        'reason', v_request.rejection_reason,
        'rejected_at', public.iso_utc(v_request.reviewed_at)
    );
    return v_response;
end;
$$;

create or replace function public.redeem_shares(
    p_member_id uuid,
    p_shares bigint,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['treasurer', 'board_chair', 'admin']::public.app_role[]
    );
    v_existing jsonb;
    v_state public.share_state;
    v_member public.members;
    v_holdings public.member_holdings;
    v_amount numeric(18, 2);
    v_request public.share_requests;
    v_approval public.approvals;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup(p_idempotency_key, 'redeem_shares');
    if v_existing is not null then
        return v_existing;
    end if;

    if p_shares is null or p_shares <= 0 then
        raise exception 'validation_failed: shares must be a positive integer';
    end if;

    select * into v_state
    from public.share_state as s
    where s.id = 1
    for update;

    select * into v_member
    from public.members as m
    where m.id = p_member_id;

    if not found then
        raise exception 'validation_failed: member not found';
    end if;
    if v_member.status <> 'verified' then
        raise exception 'not_verified: member must be verified for redemption';
    end if;

    select * into v_holdings
    from public.member_holdings as h
    where h.member_id = p_member_id
    for update;

    if not found or v_holdings.shares < p_shares then
        raise exception 'validation_failed: member holds % shares but % requested',
            coalesce(v_holdings.shares, 0), p_shares;
    end if;

    v_amount := round(p_shares * v_state.current_share_value, 2);

    if v_state.pooled_cash < v_amount then
        raise exception 'insufficient_cash: redemption needs % but pooled cash is %',
            v_amount, v_state.pooled_cash;
    end if;

    insert into public.share_requests (
        member_id,
        kind,
        shares,
        status,
        price_per_share,
        amount,
        idempotency_key
    )
    values (
        p_member_id,
        'redemption',
        p_shares,
        'pending',
        v_state.current_share_value,
        v_amount,
        p_idempotency_key
    )
    returning * into v_request;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        request_id,
        payload,
        threshold_reason
    )
    values (
        'share_redemption',
        'pending',
        v_uid,
        v_request.id,
        jsonb_build_object(
            'member_id', p_member_id,
            'member_no', v_member.member_no,
            'shares', p_shares,
            'price_per_share', public.format_money(v_state.current_share_value),
            'estimated_amount', public.format_money(v_amount),
            'request_id', v_request.id
        ),
        'Redemptions always require maker-checker approval.'
    )
    returning * into v_approval;

    update public.share_requests
    set approval_id = v_approval.id
    where id = v_request.id
    returning * into v_request;

    perform public.write_audit(
        v_uid,
        'share.redemption_requested',
        'approvals',
        v_approval.id::text,
        null,
        to_jsonb(v_approval),
        p_idempotency_key
    );

    v_response := jsonb_build_object(
        'approval_id', v_approval.id,
        'request_id', v_request.id,
        'status', v_approval.status,
        'kind', v_approval.kind,
        'member_id', p_member_id,
        'member_no', v_member.member_no,
        'shares', p_shares,
        'estimated_amount', public.format_money(v_amount),
        'created_at', public.iso_utc(v_approval.created_at)
    );

    perform public.idempotency_store(p_idempotency_key, 'redeem_shares', v_response);
    return v_response;
end;
$$;

create or replace function public.post_cash_entry(
    p_category public.cash_category,
    p_direction public.cash_direction,
    p_amount numeric,
    p_memo text,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['treasurer', 'admin']::public.app_role[]
    );
    v_existing jsonb;
    v_state public.share_state;
    v_before_state jsonb;
    v_threshold numeric;
    v_ledger public.cash_ledger;
    v_approval public.approvals;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup(p_idempotency_key, 'post_cash_entry');
    if v_existing is not null then
        return v_existing;
    end if;

    if p_category is null or p_direction is null then
        raise exception 'validation_failed: category and direction are required';
    end if;
    if p_category in ('share_purchase', 'share_redemption') then
        raise exception 'validation_failed: share cash categories are reserved for share RPCs';
    end if;
    if p_direction = 'in' and p_category in ('withdrawal', 'expense') then
        raise exception 'validation_failed: % cannot be an inflow', p_category;
    end if;
    if p_direction = 'out' and p_category in ('deposit', 'income') then
        raise exception 'validation_failed: % cannot be an outflow', p_category;
    end if;
    if p_amount is null or p_amount <= 0 then
        raise exception 'validation_failed: amount must be positive';
    end if;

    select * into v_state
    from public.share_state as s
    where s.id = 1
    for update;

    v_before_state := to_jsonb(v_state);

    if p_direction = 'out' and p_amount > v_state.pooled_cash then
        raise exception 'insufficient_cash: requested % but pooled cash is %',
            p_amount, v_state.pooled_cash;
    end if;

    v_threshold := public.setting_numeric('approval_threshold_etb', 10000);

    if p_direction = 'out' and p_amount > v_threshold then
        insert into public.approvals (
            kind,
            status,
            requested_by,
            payload,
            threshold_reason
        )
        values (
            'cash_outflow',
            'pending',
            v_uid,
            jsonb_build_object(
                'category', p_category,
                'direction', p_direction,
                'amount', public.format_money(p_amount),
                'memo', p_memo,
                'idempotency_key', p_idempotency_key
            ),
            format(
                'Cash outflow %s exceeds approval threshold %s.',
                public.format_money(p_amount),
                public.format_money(v_threshold)
            )
        )
        returning * into v_approval;

        perform public.write_audit(
            v_uid,
            'cash.outflow_pending_approval',
            'approvals',
            v_approval.id::text,
            null,
            to_jsonb(v_approval),
            p_idempotency_key
        );

        v_response := jsonb_build_object(
            'status', 'pending_approval',
            'approval_id', v_approval.id,
            'category', p_category,
            'direction', p_direction,
            'amount', public.format_money(p_amount),
            'threshold', public.format_money(v_threshold),
            'created_at', public.iso_utc(v_approval.created_at)
        );
        perform public.idempotency_store(p_idempotency_key, 'post_cash_entry', v_response);
        return v_response;
    end if;

    insert into public.cash_ledger (
        direction,
        category,
        amount,
        memo,
        idempotency_key,
        created_by
    )
    values (
        p_direction,
        p_category,
        p_amount,
        p_memo,
        p_idempotency_key,
        v_uid
    )
    returning * into v_ledger;

    update public.share_state
    set pooled_cash = pooled_cash + case
        when p_direction = 'in' then p_amount
        else -p_amount
    end
    where id = 1;

    perform public.commit_state_change(
        v_uid,
        'cash.posted',
        'cash_ledger',
        v_ledger.id::text,
        v_before_state,
        jsonb_build_object(
            'cash_ledger_id', v_ledger.id,
            'direction', v_ledger.direction,
            'category', v_ledger.category,
            'amount', public.format_money(v_ledger.amount),
            'pooled_cash', public.format_money(
                (select s.pooled_cash from public.share_state as s where s.id = 1)
            )
        ),
        p_idempotency_key,
        'cash.posted',
        jsonb_build_object(
            'cash_ledger_id', v_ledger.id,
            'direction', v_ledger.direction,
            'category', v_ledger.category,
            'amount', public.format_money(v_ledger.amount),
            'memo', v_ledger.memo,
            'posted_at', public.iso_utc(v_ledger.created_at)
        )
    );

    v_response := jsonb_build_object(
        'status', 'posted',
        'cash_ledger_id', v_ledger.id,
        'direction', v_ledger.direction,
        'category', v_ledger.category,
        'amount', public.format_money(v_ledger.amount),
        'version', (select s.version from public.share_state as s where s.id = 1),
        'posted_at', public.iso_utc(v_ledger.created_at)
    );

    perform public.idempotency_store(p_idempotency_key, 'post_cash_entry', v_response);
    return v_response;
end;
$$;

grant execute on function public.list_pending_requests() to authenticated, service_role;
grant execute on function public.confirm_share_purchase(uuid, numeric, text, uuid)
    to authenticated, service_role;
grant execute on function public.reject_share_request(uuid, text) to authenticated, service_role;
grant execute on function public.redeem_shares(uuid, bigint, uuid) to authenticated, service_role;
grant execute on function public.post_cash_entry(
    public.cash_category, public.cash_direction, numeric, text, uuid
) to authenticated, service_role;

commit;
