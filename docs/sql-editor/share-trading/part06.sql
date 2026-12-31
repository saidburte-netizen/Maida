-- Maida share trading deploy part 06
-- Source: supabase/migrations/20261227100200_share_market_chart_and_about.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Every share_state update now records a price snapshot, independent of the
-- published-price refresh schedule.
create or replace function public.share_price_live_snapshot()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_price numeric(14, 2);
    v_basis text;
    v_last public.share_price_snapshots;
begin
    if new.sold_shares = 0 then
        v_price := public.round_half_up(new.offer_price, 2);
        v_basis := 'offer';
    else
        v_price := public.round_half_up(
            (new.pooled_cash + coalesce(new.net_other_assets, 0)) / new.sold_shares,
            2
        );
        v_basis := 'computed';
    end if;
    if v_price is null or v_price <= 0 then
        return new;
    end if;
    select * into v_last
    from public.share_price_snapshots
    order by published_at desc, id desc
    limit 1;
    if found
        and v_last.price = v_price
        and v_last.basis = v_basis
        and v_last.pooled_cash = new.pooled_cash
        and v_last.net_other_assets = coalesce(new.net_other_assets, 0)
        and v_last.sold_shares = new.sold_shares
    then
        return new;
    end if;
    insert into public.share_price_snapshots (
        price, basis, pooled_cash, net_other_assets, sold_shares,
        published_by, reason
    )
    values (
        v_price, v_basis, new.pooled_cash, coalesce(new.net_other_assets, 0),
        new.sold_shares, auth.uid(), 'live'
    );
    return new;
end;
$$;

revoke all on function public.share_price_live_snapshot()
    from public, anon, authenticated;

drop trigger if exists share_state_live_price on public.share_state;

create trigger share_state_live_price
after update on public.share_state
for each row execute function public.share_price_live_snapshot();

-- Hourly scheduled snapshot. Safe to invoke repeatedly: at most one hourly
-- row is written per hour window.
create or replace function public.capture_hourly_share_price_snapshot()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_state public.share_state;
    v_price numeric(14, 2);
    v_basis text;
    v_id uuid;
begin
    if exists (
        select 1
        from public.share_price_snapshots
        where published_at > clock_timestamp() - interval '55 minutes'
    ) then
        return jsonb_build_object('captured', false);
    end if;

    select * into v_state from public.share_state where id = 1;
    if not found then
        return jsonb_build_object('captured', false);
    end if;
    if v_state.sold_shares = 0 then
        v_price := public.round_half_up(v_state.offer_price, 2);
        v_basis := 'offer';
    else
        v_price := public.round_half_up(
            (v_state.pooled_cash + coalesce(v_state.net_other_assets, 0))
            / v_state.sold_shares,
            2
        );
        v_basis := 'computed';
    end if;

    insert into public.share_price_snapshots (
        price, basis, pooled_cash, net_other_assets, sold_shares,
        published_by, reason
    )
    values (
        v_price, v_basis, v_state.pooled_cash,
        coalesce(v_state.net_other_assets, 0), v_state.sold_shares,
        null, 'hourly'
    )
    returning id into v_id;

    return jsonb_build_object('captured', true, 'snapshot_id', v_id);
end;
$$;

commit;
