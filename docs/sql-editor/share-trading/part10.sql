-- Maida share trading deploy part 10
-- Source: supabase/migrations/20261227100200_share_market_chart_and_about.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.get_share_about()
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
    v_last timestamptz;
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
    select max(s.published_at) into v_last
    from public.share_price_snapshots as s;
    v_last := coalesce(v_last, v_state.updated_at);

    return jsonb_build_object(
        'name', coalesce(
            public.setting_text('share_public_name'), 'Maida SACCO share'
        ),
        'authorized_shares', v_state.authorized_shares,
        'offered_shares', v_state.authorized_shares,
        'sold_shares', v_state.sold_shares,
        'circulating_shares', v_state.sold_shares,
        'available_shares', v_state.authorized_shares - v_state.sold_shares,
        'pooled_cash', public.format_money(v_state.pooled_cash),
        'net_other_assets', public.format_money(
            coalesce(v_state.net_other_assets, 0)
        ),
        'total_nav', public.format_money(
            v_state.pooled_cash + coalesce(v_state.net_other_assets, 0)
        ),
        'offer_price', public.format_money(v_state.offer_price),
        'live_price', public.format_money(v_price),
        'price_basis', v_basis,
        'last_price_update', public.iso_utc(v_last),
        'last_updated_at', public.iso_utc(v_state.updated_at),
        'market_open', public.setting_boolean('share_market_open', true)
    );
end;
$$;

revoke all on function public.get_share_candles(text, timestamptz, timestamptz)
    from public, anon;

revoke all on function public.get_share_market_summary() from public, anon;

revoke all on function public.get_share_about() from public, anon;

grant execute on function public.get_share_candles(text, timestamptz, timestamptz)
    to authenticated, service_role;

grant execute on function public.get_share_market_summary()
    to authenticated, service_role;

grant execute on function public.get_share_about()
    to authenticated, service_role;

commit;
