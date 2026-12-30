-- Maida share trading deploy part 15
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.create_share_request(
    p_type text,
    p_shares bigint,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_verified();
    v_existing jsonb;
    v_state public.share_state;
    v_price numeric(18, 2);
    v_amount numeric(18, 2);
    v_request public.share_requests;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup(
        p_idempotency_key, 'create_share_request'
    );
    if v_existing is not null then
        return v_existing;
    end if;

    if p_type is null or p_type not in ('buy', 'sell') then
        raise exception 'validation_failed: request type must be buy or sell';
    end if;
    if p_shares is null or p_shares <= 0 then
        raise exception 'validation_failed: shares must be a positive whole number';
    end if;
    if p_shares > 1000000000 then
        raise exception 'validation_failed: shares quantity is too large';
    end if;
    if not public.setting_boolean('share_market_open', true) then
        raise exception 'market_closed: share trading is currently closed';
    end if;

    select * into v_state from public.share_state where id = 1 for update;
    if not found then
        raise exception 'server_error: share state missing';
    end if;

    if exists (
        select 1
        from public.share_requests as r
        where r.member_id = v_uid
          and r.type = p_type
          and r.status in ('open', 'in_review')
    ) then
        raise exception 'conflict: you already have an active % request', p_type;
    end if;

    if p_type = 'buy' then
        if p_shares > v_state.authorized_shares - v_state.sold_shares then
            raise exception 'insufficient_remaining_shares: requested % but only % remain',
                p_shares, v_state.authorized_shares - v_state.sold_shares;
        end if;
    else
        if coalesce((
            select h.shares
            from public.member_holdings as h
            where h.member_id = v_uid
        ), 0) < p_shares then
            raise exception 'insufficient_shares: you do not hold enough shares to sell';
        end if;
    end if;

    v_price := case
        when v_state.sold_shares = 0 then v_state.offer_price
        else v_state.current_share_value
    end;
    if v_price is null or v_price <= 0 then
        raise exception 'server_error: live share price is unavailable';
    end if;
    v_amount := round(p_shares * v_price, 2);

    insert into public.share_requests (
        member_id, kind, type, shares, shares_requested,
        price_per_share, quoted_price, amount, status, idempotency_key
    )
    values (
        v_uid,
        case p_type when 'buy' then 'purchase'::public.share_request_kind
            else 'redemption'::public.share_request_kind end,
        p_type,
        p_shares,
        p_shares,
        v_price,
        v_price,
        v_amount,
        'open'::public.request_status,
        p_idempotency_key
    )
    returning * into v_request;

    perform public.add_share_request_system_message(
        v_request.id,
        v_uid,
        'member',
        format(
            'New %s request for %s shares at quoted price ETB %s (estimated ETB %s). Final price is confirmed on approval.',
            p_type, p_shares, public.format_money(v_price),
            public.format_money(v_amount)
        )
    );
    perform public.write_audit(
        v_uid,
        'share.request_created',
        'share_requests',
        v_request.id::text,
        null,
        public.share_trade_request_json(v_request),
        null
    );
    perform public.write_outbox(
        'share.request_created',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_uid,
            'type', p_type,
            'shares', p_shares,
            'quoted_price', public.format_money(v_price),
            'amount', public.format_money(v_amount)
        )
    );

    v_response := public.share_trade_request_json(v_request);
    perform public.idempotency_store(
        p_idempotency_key, 'create_share_request', v_response
    );
    return v_response;
end;
$$;

commit;
