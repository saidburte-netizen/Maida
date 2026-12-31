-- Maida share trading deploy part 09
-- Source: supabase/migrations/20261227100200_share_market_chart_and_about.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.get_share_market_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_state public.share_state;
    v_price numeric(18, 2);
    v_basis text;
    v_now timestamptz := clock_timestamp();
    v_old24 numeric(18, 2);
    v_old7 numeric(18, 2);
    v_old30 numeric(18, 2);
    v_high24 numeric(18, 2);
    v_low24 numeric(18, 2);
    v_volume24 bigint;
    v_ath numeric(18, 2);
    v_atl numeric(18, 2);
begin
    perform public.require_state_reader();
    select * into v_state from public.share_state where id = 1;
    if not found then
        raise exception 'server_error: share state missing';
    end if;

    if v_state.sold_shares = 0 then
        v_price := v_state.offer_price;
        v_basis := 'offer';
    else
        v_price := v_state.current_share_value;
        v_basis := 'computed';
    end if;

    select price into v_old24
    from public.share_price_snapshots
    where published_at <= v_now - interval '24 hours'
    order by published_at desc, id desc limit 1;
    if v_old24 is null then
        select price into v_old24
        from public.share_price_snapshots
        order by published_at desc, id desc limit 1;
    end if;

    select price into v_old7
    from public.share_price_snapshots
    where published_at <= v_now - interval '7 days'
    order by published_at desc, id desc limit 1;
    if v_old7 is null then
        select price into v_old7
        from public.share_price_snapshots
        order by published_at asc, id asc limit 1;
    end if;

    select price into v_old30
    from public.share_price_snapshots
    where published_at <= v_now - interval '30 days'
    order by published_at desc, id desc limit 1;
    if v_old30 is null then
        select price into v_old30
        from public.share_price_snapshots
        order by published_at asc, id asc limit 1;
    end if;

    select
        greatest(v_price, coalesce(max(price), v_price)),
        least(v_price, coalesce(min(price), v_price))
    into v_high24, v_low24
    from public.share_price_snapshots
    where published_at >= v_now - interval '24 hours';

    select coalesce(sum(abs(shares)), 0)::bigint into v_volume24
    from public.share_ledger
    where kind in ('issue', 'redeem')
      and created_at >= v_now - interval '24 hours';

    select
        greatest(v_price, coalesce(max(price), v_price)),
        least(v_price, coalesce(min(price), v_price))
    into v_ath, v_atl
    from public.share_price_snapshots;

    return jsonb_build_object(
        'price', public.format_money(v_price),
        'price_basis', v_basis,
        'change_24h_percent', case
            when v_old24 is null or v_old24 = 0 then 0
            else round((v_price - v_old24) / v_old24 * 100, 2)
        end,
        'change_7d_percent', case
            when v_old7 is null or v_old7 = 0 then 0
            else round((v_price - v_old7) / v_old7 * 100, 2)
        end,
        'change_30d_percent', case
            when v_old30 is null or v_old30 = 0 then 0
            else round((v_price - v_old30) / v_old30 * 100, 2)
        end,
        'high_24h', public.format_money(v_high24),
        'low_24h', public.format_money(v_low24),
        'volume_24h', v_volume24,
        'all_time_high', public.format_money(v_ath),
        'all_time_low', public.format_money(v_atl),
        'market_open', public.setting_boolean('share_market_open', true),
        'offer_price', public.format_money(v_state.offer_price),
        'last_price_update', public.iso_utc(coalesce(
            (
                select max(published_at)
                from public.share_price_snapshots
            ),
            v_state.updated_at
        )),
        'as_of', public.iso_utc(v_state.updated_at)
    );
end;
$$;

commit;
