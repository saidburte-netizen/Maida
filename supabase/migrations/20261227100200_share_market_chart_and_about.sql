-- Share market data for the exchange chart, market summary and About panel.
-- Snapshots are recorded after every share-state price change, can be
-- captured hourly and can be backfilled from historical share_snapshots.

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

-- Backfills missing daily price snapshots from the immutable share state
-- history. Existing snapshots are never modified.
create or replace function public.backfill_share_price_history(
    p_days integer default 365
)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_days integer := least(greatest(coalesce(p_days, 365), 1), 3650);
    v_count integer := 0;
    v_row record;
begin
    for v_row in
        select distinct on (s.as_of::date)
            s.as_of,
            s.current_share_value,
            s.pooled_cash,
            s.net_other_assets,
            s.sold_shares,
            s.offer_price
        from public.share_snapshots as s
        where s.as_of >= clock_timestamp() - make_interval(days => v_days)
          and not exists (
              select 1
              from public.share_price_snapshots as p
              where p.published_at::date = s.as_of::date
          )
        order by s.as_of::date, s.as_of asc, s.version asc
    loop
        insert into public.share_price_snapshots (
            price, basis, pooled_cash, net_other_assets, sold_shares,
            published_at, published_by, reason
        )
        values (
            v_row.current_share_value,
            case when v_row.sold_shares = 0 then 'offer' else 'computed' end,
            v_row.pooled_cash,
            coalesce(v_row.net_other_assets, 0),
            v_row.sold_shares,
            v_row.as_of,
            null,
            'backfill'
        );
        v_count := v_count + 1;
    end loop;
    return v_count;
end;
$$;

-- A fresh launch database only has the initial state snapshot, so there is no
-- useful history yet. Upgraded databases with operations get a backfill.
do $$
begin
    if exists (select 1 from public.share_snapshots where version > 1) then
        perform public.backfill_share_price_history(3650);
    end if;
end
$$;

do $$
begin
    if to_regprocedure('cron.schedule(text, text, text)') is not null then
        perform cron.schedule(
            'maida-hourly-share-price-snapshot',
            '5 * * * *',
            'select public.capture_hourly_share_price_snapshot()'
        );
    end if;
exception
    when others then
        raise notice 'hourly share price cron was not scheduled: %', sqlerrm;
end
$$;

revoke all on function public.capture_hourly_share_price_snapshot()
    from public, anon, authenticated;
revoke all on function public.backfill_share_price_history(integer)
    from public, anon, authenticated;
grant execute on function public.capture_hourly_share_price_snapshot()
    to service_role;
grant execute on function public.backfill_share_price_history(integer)
    to service_role;

create or replace function public.get_share_candles(
    p_interval text,
    p_from timestamptz default null,
    p_to timestamptz default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_interval text := coalesce(p_interval, '1D');
    v_from timestamptz;
    v_to timestamptz := coalesce(p_to, clock_timestamp());
    v_step interval;
    v_first timestamptz;
    v_last timestamptz;
    v_origin constant timestamptz := timestamptz '2000-01-03 00:00:00+00';
    v_max_buckets constant integer := 1200;
    v_snapshot_count integer;
    v_fallback numeric(18, 2);
    v_state public.share_state;
    v_candles jsonb;
begin
    perform public.require_state_reader();

    v_step := case v_interval
        when '15m' then interval '15 minutes'
        when '1h' then interval '1 hour'
        when '4h' then interval '4 hours'
        when '1D' then interval '1 day'
        when '1W' then interval '7 days'
        else null
    end;
    if v_step is null then
        raise exception 'validation_failed: interval must be 15m, 1h, 4h, 1D or 1W';
    end if;

    if p_from is null then
        v_from := case v_interval
            when '15m' then v_to - interval '12 hours'
            when '1h' then v_to - interval '3 days'
            when '4h' then v_to - interval '30 days'
            when '1D' then v_to - interval '180 days'
            else v_to - interval '730 days'
        end;
    else
        v_from := p_from;
    end if;
    if v_from > v_to then
        raise exception 'validation_failed: start must be before end';
    end if;

    v_last := date_bin(v_step, v_to, v_origin);
    v_first := date_bin(v_step, v_from, v_origin);
    if extract(epoch from (v_last - v_first))
        / extract(epoch from v_step) > v_max_buckets
    then
        v_first := v_last - make_interval(
            secs => v_max_buckets * extract(epoch from v_step)
        );
        v_first := date_bin(v_step, v_first, v_origin);
    end if;

    select * into v_state from public.share_state where id = 1;

    select price into v_fallback
    from public.share_price_snapshots
    where published_at < v_first
    order by published_at desc, id desc
    limit 1;
    if v_fallback is null then
        select price into v_fallback
        from public.share_price_snapshots
        order by published_at asc, id asc
        limit 1;
    end if;
    if v_fallback is null and v_state.id is not null then
        v_fallback := case
            when v_state.sold_shares = 0 then v_state.offer_price
            else v_state.current_share_value
        end;
    end if;

    with buckets as (
        select generate_series(v_first, v_last, v_step) as bucket
    ),
    agg as (
        select
            date_bin(v_step, p.published_at, v_origin) as bucket,
            (array_agg(
                p.price order by p.published_at asc, p.id asc
            ))[1] as open_price,
            max(p.price) as high_price,
            min(p.price) as low_price,
            (array_agg(
                p.price order by p.published_at desc, p.id desc
            ))[1] as close_price
        from public.share_price_snapshots as p
        where p.published_at >= v_first
          and p.published_at < v_last + v_step
        group by 1
    ),
    volume as (
        select
            date_bin(v_step, l.created_at, v_origin) as bucket,
            coalesce(sum(abs(l.shares)), 0)::bigint as traded_volume
        from public.share_ledger as l
        where l.kind in ('issue', 'redeem')
          and l.created_at >= v_first
          and l.created_at < v_last + v_step
        group by 1
    ),
    series as (
        select
            b.bucket,
            a.open_price,
            a.high_price,
            a.low_price,
            a.close_price,
            coalesce(v.traded_volume, 0) as traded_volume,
            coalesce(
                a.open_price,
                (
                    select p.price
                    from public.share_price_snapshots as p
                    where p.published_at < b.bucket
                    order by p.published_at desc, p.id desc
                    limit 1
                ),
                v_fallback
            ) as carried_close
        from buckets as b
        left join agg as a on a.bucket = b.bucket
        left join volume as v on v.bucket = b.bucket
    )
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'bucket', public.iso_utc(s.bucket),
                'time', public.iso_utc(s.bucket),
                'open', public.format_money(
                    coalesce(s.open_price, s.carried_close)
                ),
                'high', public.format_money(
                    coalesce(s.high_price, s.carried_close)
                ),
                'low', public.format_money(
                    coalesce(s.low_price, s.carried_close)
                ),
                'close', public.format_money(
                    coalesce(s.close_price, s.carried_close)
                ),
                'volume', s.traded_volume
            )
            order by s.bucket asc
        ),
        '[]'::jsonb
    )
    into v_candles
    from series as s;

    select count(*) into v_snapshot_count
    from public.share_price_snapshots
    where published_at >= v_first
      and published_at < v_last + v_step;

    return jsonb_build_object(
        'interval', v_interval,
        'from', public.iso_utc(v_first),
        'to', public.iso_utc(v_last),
        'snapshot_count', v_snapshot_count,
        'candles', v_candles
    );
end;
$$;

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
