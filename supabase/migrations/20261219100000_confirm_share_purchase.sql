-- Session-local assembly helper; never exposed as a public relation.
create temporary table _fn_parts (id serial primary key, grp int, txt text);
delete from _fn_parts
where grp = 3;

insert into _fn_parts (grp, txt) values (3, $chunk$CREATE OR REPLACE FUNCTION public.confirm_share_purchase(p_request_id uuid, p_cash_received numeric, p_payment_ref text, p_idempotency_key uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
    v_price numeric(18, 2);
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

    if v_state.sold_shares = 0 and v_state.pooled_cash <> 0 then
        raise exception 'validation_failed: pooled cash is % with no shares sold; clear it first',
            v_state.pooled_cash;
    end if;
    v_price := case when v_state.sold_shares = 0 then v_state.offer_price
                    else v_state.current_share_value end;
    v_amount := round(v_request.shares * v_price, 2);

    if p_cash_received < v_amount then
        raise exception 'insufficient_cash: cash received % is less than amount due %',
            p_cash_received, v_amount;
    end if;
    if p_cash_received > v_amount then
        raise exception 'validation_failed: cash received % exceeds amount due %',
            p_cash_received, v_amount;
    end if;

    v_before_request := to_jsonb(v_request);

$chunk$);
insert into _fn_parts (grp, txt) values (3, $chunk$    insert into public.share_ledger (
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
        v_price,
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

    perform public.apply_state_change(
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
$chunk$);
insert into _fn_parts (grp, txt) values (3, $chunk$            'price_per_share', public.format_money(v_share_ledger.price_per_share),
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
$function$;
$chunk$);

do $x$ begin execute (select string_agg(txt,'' order by id) from _fn_parts where grp=3); delete from _fn_parts where grp=3; end $x$;
