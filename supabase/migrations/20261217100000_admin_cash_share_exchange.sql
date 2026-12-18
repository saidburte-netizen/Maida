-- Admin cash/share exchange at the live share price.
-- Cash in issues shares; cash out redeems shares. Additive/forward-only;
-- does not change the share-state contract v1 or any existing function.

create or replace function public.admin_quote_exchange(
    p_amount numeric default null,
    p_shares bigint default null
) returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_s public.share_state;
    v_price numeric(18, 2);
    v_shares bigint;
    v_amount numeric(18, 2);
begin
    select * into v_s from public.share_state where id = 1;
    v_price := case when v_s.sold_shares = 0 then v_s.offer_price
                    else v_s.current_share_value end;
    if p_shares is not null and p_shares > 0 then
        v_shares := p_shares;
        v_amount := round(p_shares * v_price, 2);
    elsif p_amount is not null and p_amount > 0 then
        v_shares := floor(p_amount / v_price)::bigint;
        v_amount := round(v_shares * v_price, 2);
    else
        raise exception 'validation_failed: give an amount or a share count';
    end if;
    return jsonb_build_object(
        'price_per_share', public.format_money(v_price),
        'shares', v_shares,
        'amount', public.format_money(v_amount),
        'remainder', public.format_money(coalesce(p_amount, v_amount) - v_amount),
        'pooled_cash', public.format_money(v_s.pooled_cash),
        'sold_shares', v_s.sold_shares,
        'remaining_shares', v_s.authorized_shares - v_s.sold_shares
    );
end;
$$;

create or replace function public.admin_issue_shares(
    p_member_id uuid,
    p_shares bigint,
    p_payment_ref text,
    p_idempotency_key uuid
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_existing jsonb;
    v_s public.share_state;
    v_before jsonb;
    v_m public.members;
    v_price numeric(18, 2);
    v_amount numeric(18, 2);
    v_sl public.share_ledger;
    v_cl public.cash_ledger;
    v_resp jsonb;
begin
    v_existing := public.idempotency_lookup(
        p_idempotency_key, 'admin_issue_shares'
    );
    if v_existing is not null then
        return v_existing;
    end if;
    if p_shares is null or p_shares <= 0 then
        raise exception 'validation_failed: shares must be positive';
    end if;
    if nullif(btrim(p_payment_ref), '') is null then
        raise exception 'validation_failed: payment reference is required';
    end if;

    select * into v_s from public.share_state where id = 1 for update;
    v_before := to_jsonb(v_s);

    select * into v_m from public.members where id = p_member_id;
    if not found or v_m.status <> 'verified' then
        raise exception 'not_verified: holder must be a verified member';
    end if;
    if p_shares > v_s.authorized_shares - v_s.sold_shares then
        raise exception 'insufficient_remaining_shares: requested % but only % remain',
            p_shares, v_s.authorized_shares - v_s.sold_shares;
    end if;
    if v_s.sold_shares = 0 and v_s.pooled_cash <> 0 then
        raise exception 'validation_failed: pooled cash is % with no shares sold; clear it first',
            v_s.pooled_cash;
    end if;

    v_price := case when v_s.sold_shares = 0 then v_s.offer_price
                    else v_s.current_share_value end;
    v_amount := round(p_shares * v_price, 2);

    insert into public.share_ledger (
        member_id, kind, shares, price_per_share, amount, idempotency_key, created_by
    ) values (
        p_member_id, 'issue', p_shares, v_price, v_amount, p_idempotency_key, v_uid
    ) returning * into v_sl;

    insert into public.cash_ledger (
        direction, category, amount, memo, payment_ref, ref_share_ledger_id,
        idempotency_key, created_by
    ) values (
        'in', 'share_purchase', v_amount, 'Admin share issue',
        btrim(p_payment_ref), v_sl.id, p_idempotency_key, v_uid
    ) returning * into v_cl;

    insert into public.member_holdings (member_id, shares)
    values (p_member_id, p_shares)
    on conflict (member_id) do update
    set shares = public.member_holdings.shares + excluded.shares,
        updated_at = clock_timestamp();

    update public.share_state
    set sold_shares = sold_shares + p_shares,
        sold_value = sold_value + v_amount,
        pooled_cash = pooled_cash + v_amount
    where id = 1;

    perform public.write_outbox(
        'cash.posted',
        jsonb_build_object(
            'cash_ledger_id', v_cl.id,
            'direction', 'in',
            'category', 'share_purchase',
            'amount', public.format_money(v_amount),
            'share_ledger_id', v_sl.id,
            'posted_at', public.iso_utc(v_cl.created_at)
        )
    );

    perform public.apply_state_change(
        v_uid,
        'share.admin_issued',
        'share_ledger',
        v_sl.id::text,
        jsonb_build_object('state', v_before),
        jsonb_build_object(
            'share_ledger_id', v_sl.id, 'cash_ledger_id', v_cl.id
        ),
        p_idempotency_key,
        'share.issued',
        jsonb_build_object(
            'member_id', p_member_id,
            'member_no', v_m.member_no,
            'share_ledger_id', v_sl.id,
            'shares', p_shares,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount),
            'issued_at', public.iso_utc(v_sl.created_at)
        )
    );

    v_resp := jsonb_build_object(
        'share_ledger_id', v_sl.id,
        'cash_ledger_id', v_cl.id,
        'shares', p_shares,
        'price_per_share', public.format_money(v_price),
        'amount', public.format_money(v_amount),
        'version', (select version from public.share_state where id = 1)
    );
    perform public.idempotency_store(
        p_idempotency_key, 'admin_issue_shares', v_resp
    );
    return v_resp;
end;
$$;

create or replace function public.admin_redeem_shares(
    p_member_id uuid,
    p_shares bigint,
    p_payment_ref text,
    p_idempotency_key uuid
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_existing jsonb;
    v_s public.share_state;
    v_before jsonb;
    v_m public.members;
    v_h public.member_holdings;
    v_price numeric(18, 2);
    v_amount numeric(18, 2);
    v_sl public.share_ledger;
    v_cl public.cash_ledger;
    v_resp jsonb;
begin
    v_existing := public.idempotency_lookup(
        p_idempotency_key, 'admin_redeem_shares'
    );
    if v_existing is not null then
        return v_existing;
    end if;
    if p_shares is null or p_shares <= 0 then
        raise exception 'validation_failed: shares must be positive';
    end if;
    if nullif(btrim(p_payment_ref), '') is null then
        raise exception 'validation_failed: payment reference is required';
    end if;

    select * into v_s from public.share_state where id = 1 for update;
    v_before := to_jsonb(v_s);

    select * into v_m from public.members where id = p_member_id;
    if not found then
        raise exception 'validation_failed: member not found';
    end if;
    select * into v_h
    from public.member_holdings
    where member_id = p_member_id
    for update;
    if not found or v_h.shares < p_shares then
        raise exception 'validation_failed: member holds % shares but % requested',
            coalesce(v_h.shares, 0), p_shares;
    end if;

    v_price := v_s.current_share_value;
    v_amount := round(p_shares * v_price, 2);
    if v_s.pooled_cash < v_amount then
        raise exception 'insufficient_cash: redemption needs % but pooled cash is %',
            v_amount, v_s.pooled_cash;
    end if;

    insert into public.share_ledger (
        member_id, kind, shares, price_per_share, amount, idempotency_key, created_by
    ) values (
        p_member_id, 'redeem', -p_shares, v_price, -v_amount, p_idempotency_key, v_uid
    ) returning * into v_sl;

    insert into public.cash_ledger (
        direction, category, amount, memo, payment_ref, ref_share_ledger_id,
        idempotency_key, created_by
    ) values (
        'out', 'share_redemption', v_amount, 'Admin share redemption',
        btrim(p_payment_ref), v_sl.id, p_idempotency_key, v_uid
    ) returning * into v_cl;

    update public.member_holdings
    set shares = shares - p_shares, updated_at = clock_timestamp()
    where member_id = p_member_id;

    update public.share_state
    set sold_shares = sold_shares - p_shares,
        sold_value = sold_value - v_amount,
        pooled_cash = pooled_cash - v_amount
    where id = 1;

    perform public.write_outbox(
        'cash.posted',
        jsonb_build_object(
            'cash_ledger_id', v_cl.id,
            'direction', 'out',
            'category', 'share_redemption',
            'amount', public.format_money(v_amount),
            'share_ledger_id', v_sl.id,
            'posted_at', public.iso_utc(v_cl.created_at)
        )
    );

    perform public.apply_state_change(
        v_uid,
        'share.admin_redeemed',
        'share_ledger',
        v_sl.id::text,
        jsonb_build_object('state', v_before),
        jsonb_build_object(
            'share_ledger_id', v_sl.id, 'cash_ledger_id', v_cl.id
        ),
        p_idempotency_key,
        'share.redeemed',
        jsonb_build_object(
            'member_id', p_member_id,
            'member_no', v_m.member_no,
            'share_ledger_id', v_sl.id,
            'shares', p_shares,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount),
            'redeemed_at', public.iso_utc(v_sl.created_at)
        )
    );

    v_resp := jsonb_build_object(
        'share_ledger_id', v_sl.id,
        'cash_ledger_id', v_cl.id,
        'shares', p_shares,
        'price_per_share', public.format_money(v_price),
        'amount', public.format_money(v_amount),
        'version', (select version from public.share_state where id = 1)
    );
    perform public.idempotency_store(
        p_idempotency_key, 'admin_redeem_shares', v_resp
    );
    return v_resp;
end;
$$;

revoke all on function public.admin_quote_exchange(numeric, bigint) from public, anon;

revoke all on function public.admin_issue_shares(uuid, bigint, text, uuid)
    from public, anon;

revoke all on function public.admin_redeem_shares(uuid, bigint, text, uuid)
    from public, anon;

grant execute on function public.admin_quote_exchange(numeric, bigint)
    to authenticated, service_role;

grant execute on function public.admin_issue_shares(uuid, bigint, text, uuid)
    to authenticated, service_role;

grant execute on function public.admin_redeem_shares(uuid, bigint, text, uuid)
    to authenticated, service_role;
