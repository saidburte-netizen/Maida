-- Maida share trading deploy part 07
-- Source: supabase/migrations/20261227100200_share_market_chart_and_about.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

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

commit;
