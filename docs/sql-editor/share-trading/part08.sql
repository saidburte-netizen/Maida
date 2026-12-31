-- Maida share trading deploy part 08
-- Source: supabase/migrations/20261227100200_share_market_chart_and_about.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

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

commit;
