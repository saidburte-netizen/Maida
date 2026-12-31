-- Maida share trading deploy part 30
-- Source: supabase/migrations/20261231100000_admin_share_amount_value.sql
-- Run parts in numeric order in the Supabase SQL Editor.

-- Admin editor for the real share amount (authorized shares) and its total
-- value. The per-share price is derived from total value / total shares and
-- becomes the live share price used by the dashboard, charts and reports.
-- Additive/forward-only; all ledger and snapshot invariants are preserved.

create or replace function public.admin_set_share_amount_and_value(
    p_total_shares bigint,
    p_total_value numeric,
    p_reason text,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_existing jsonb;
    v_s public.share_state;
    v_before jsonb;
    v_price numeric(18, 2);
    v_effective_total numeric(18, 2);
    v_noa numeric(18, 2);
    v_approval public.approvals;
    v_new public.share_state;
    v_resp jsonb;
begin
    v_existing := public.idempotency_lookup(
        p_idempotency_key,
        'admin_set_share_amount_and_value'
    );
    if v_existing is not null then
        return v_existing;
    end if;
    if p_total_shares is null or p_total_shares <= 0 then
        raise exception 'validation_failed: total shares must be positive';
    end if;
    if p_total_shares > 1000000000 then
        raise exception 'validation_failed: total shares cannot exceed 1000000000';
    end if;
    if p_total_value is null or p_total_value <= 0 then
        raise exception 'validation_failed: total value must be positive';
    end if;
    if p_total_value > 1000000000000 then
        raise exception 'validation_failed: total value cannot exceed 1000000000000';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    v_price := public.round_half_up(
        p_total_value / p_total_shares,
        2
    )::numeric(18, 2);
    if v_price <= 0 then
        raise exception 'validation_failed: value per share must be at least 0.01';
    end if;

    select * into v_s
    from public.share_state
    where id = 1
    for update;

    if not found then
        raise exception 'server_error: share state missing';
    end if;
    if p_total_shares < v_s.sold_shares then
        raise exception 'validation_failed: total shares cannot be less than sold shares (%)', v_s.sold_shares;
    end if;

    v_before := to_jsonb(v_s);
    v_noa := v_s.net_other_assets;
    if v_s.sold_shares > 0 then
        v_noa := public.round_half_up(
            v_price * v_s.sold_shares - v_s.pooled_cash,
            2
        )::numeric(18, 2);
    end if;
    v_effective_total := (v_price * p_total_shares)::numeric(18, 2);

    update public.share_state
    set
        authorized_shares = p_total_shares,
        offer_price = case
            when v_s.sold_shares = 0 then v_price else v_s.offer_price
        end,
        net_other_assets = v_noa
    where id = 1;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        payload,
        threshold_reason,
        reason,
        decided_at
    )
    values (
        'valuation_adjustment',
        'approved',
        v_uid,
        jsonb_build_object(
            'total_shares', p_total_shares,
            'previous_total_shares', v_s.authorized_shares,
            'total_value', public.format_money(v_effective_total),
            'target_price', public.format_money(v_price),
            'previous_price', public.format_money(v_s.current_share_value),
            'net_other_assets', public.format_money(v_noa),
            'previous_net_other_assets', public.format_money(v_s.net_other_assets),
            'delta', public.format_money(v_noa - v_s.net_other_assets),
            'reason', btrim(p_reason)
        ),
        'Admin-direct share amount and value edit.',
        btrim(p_reason),
        clock_timestamp()
    )
    returning * into v_approval;

    v_new := public.apply_state_change(
        v_uid,
        'share_amounts.admin_set',
        'share_state',
        '1',
        v_before,
        jsonb_build_object(
            'authorized_shares', p_total_shares,
            'previous_authorized_shares', v_s.authorized_shares,
            'total_value', public.format_money(v_effective_total),
            'target_price', public.format_money(v_price),
            'previous_price', public.format_money(v_s.current_share_value),
            'net_other_assets', public.format_money(v_noa),
            'reason', btrim(p_reason),
            'applied_by_admin', true,
            'approval_id', v_approval.id
        ),
        p_idempotency_key,
        'share.amount_value_set',
        jsonb_build_object(
            'authorized_shares', p_total_shares,
            'total_value', public.format_money(v_effective_total),
            'price', public.format_money(v_new.current_share_value),
            'reason', btrim(p_reason)
        )
    );

    v_resp := jsonb_build_object(
        'authorized_shares', v_new.authorized_shares,
        'total_value', public.format_money(v_effective_total),
        'price', public.format_money(v_new.current_share_value),
        'previous_authorized_shares', v_s.authorized_shares,
        'previous_price', public.format_money(v_s.current_share_value),
        'previous_total_value', public.format_money(
            v_s.authorized_shares * v_s.current_share_value
        ),
        'method', case
            when v_s.sold_shares = 0 then 'offer_price'
            else 'valuation_adjustment'
        end,
        'net_other_assets', public.format_money(v_new.net_other_assets),
        'sold_shares', v_new.sold_shares
    );
    perform public.idempotency_store(
        p_idempotency_key,
        'admin_set_share_amount_and_value',
        v_resp
    );
    return v_resp;
end;
$$;

revoke all on function public.admin_set_share_amount_and_value(
    bigint, numeric, text, uuid
) from public, anon;
grant execute on function public.admin_set_share_amount_and_value(
    bigint, numeric, text, uuid
) to authenticated, service_role;
