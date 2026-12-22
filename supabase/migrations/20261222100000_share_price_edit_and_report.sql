-- Admin price edit, share report, and minimum app build gate.
-- Additive/forward-only; does not change the share-state contract.

create or replace function public.admin_set_share_price(
    p_target_price numeric,
    p_reason text,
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
    v_target numeric(18, 2);
    v_noa numeric(18, 2);
    v_new public.share_state;
    v_resp jsonb;
begin
    v_existing := public.idempotency_lookup(p_idempotency_key, 'admin_set_share_price');
    if v_existing is not null then
        return v_existing;
    end if;
    if p_target_price is null or p_target_price <= 0 then
        raise exception 'validation_failed: price must be positive';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;
    v_target := round(p_target_price, 2);

    select * into v_s from public.share_state where id = 1 for update;
    v_before := to_jsonb(v_s);

    if v_s.sold_shares = 0 then
        update public.share_state set offer_price = v_target where id = 1;
    else
        v_noa := round(v_target * v_s.sold_shares - v_s.pooled_cash, 2);
        update public.share_state set net_other_assets = v_noa where id = 1;
    end if;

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
            'target_price', public.format_money(v_target),
            'previous_price', public.format_money(v_s.current_share_value),
            'reason', btrim(p_reason)
        ),
        'Admin-direct price edit.',
        btrim(p_reason),
        clock_timestamp()
    );

    v_new := public.apply_state_change(
        v_uid,
        'share_price.admin_set',
        'share_state',
        '1',
        v_before,
        jsonb_build_object(
            'target_price', public.format_money(v_target),
            'previous_price', public.format_money(v_s.current_share_value),
            'reason', btrim(p_reason)
        ),
        p_idempotency_key,
        'share.price_set',
        jsonb_build_object(
            'new_price', public.format_money(v_target),
            'reason', btrim(p_reason)
        )
    );

    v_resp := jsonb_build_object(
        'price', public.format_money(v_new.current_share_value),
        'previous_price', public.format_money(v_s.current_share_value),
        'method', case
            when v_s.sold_shares = 0 then 'offer_price'
            else 'valuation_adjustment'
        end,
        'net_other_assets', public.format_money(v_new.net_other_assets)
    );
    perform public.idempotency_store(p_idempotency_key, 'admin_set_share_price', v_resp);
    return v_resp;
end;
$$;

create or replace function public.get_share_report(p_days integer default 30)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_days integer := least(greatest(coalesce(p_days, 30), 1), 366);
    v_today date := date_trunc('day', clock_timestamp())::date;
    v_since timestamptz;
begin
    perform public.require_state_reader();
    v_since := v_today::timestamptz - ((v_days - 1) * interval '1 day');
    return jsonb_build_object(
        'summary', (
            select jsonb_build_object(
                'price', public.format_money(s.current_share_value),
                'sold_shares', s.sold_shares,
                'remaining_shares', s.authorized_shares - s.sold_shares,
                'pooled_cash', public.format_money(s.pooled_cash),
                'net_other_assets', public.format_money(s.net_other_assets),
                'holders', (
                    select count(*)
                    from public.member_holdings
                    where shares > 0
                ),
                'total_issued', coalesce((
                    select sum(shares)
                    from public.share_ledger
                    where kind = 'issue'
                ), 0),
                'total_redeemed', coalesce((
                    select -sum(shares)
                    from public.share_ledger
                    where kind = 'redeem'
                ), 0)
            )
            from public.share_state as s
            where s.id = 1
        ),
        'series', coalesce((
            select jsonb_agg(
                jsonb_build_object(
                    'day', d.day,
                    'price', public.format_money(d.price),
                    'pooled_cash', public.format_money(d.pooled_cash),
                    'sold_shares', d.sold_shares,
                    'issued', coalesce(l.issued, 0),
                    'redeemed', coalesce(l.redeemed, 0)
                )
                order by d.day
            )
            from (
                with snapshot_days as (
                    select distinct on (published_at::date)
                        published_at::date as day,
                        price,
                        pooled_cash,
                        sold_shares
                    from public.share_price_snapshots
                    where published_at >= v_since
                    order by published_at::date, published_at desc
                )
                select
                    sd.day,
                    case when sd.day = v_today
                        then s.current_share_value else sd.price end as price,
                    case when sd.day = v_today
                        then s.pooled_cash else sd.pooled_cash end as pooled_cash,
                    case when sd.day = v_today
                        then s.sold_shares else sd.sold_shares end as sold_shares
                from snapshot_days as sd
                cross join public.share_state as s
                where s.id = 1
            ) as d
            left join (
                select
                    created_at::date as day,
                    sum(shares) filter (where kind = 'issue') as issued,
                    -sum(shares) filter (where kind = 'redeem') as redeemed
                from public.share_ledger
                where created_at >= v_since
                group by 1
            ) as l on l.day = d.day
        ), '[]'::jsonb)
    );
end;
$$;

insert into public.app_settings (key, value, description)
values
    (
        'min_app_build',
        '0'::jsonb,
        'Lowest app build number allowed to run; older builds must update'
    ),
    (
        'play_store_url',
        '""'::jsonb,
        'Google Play link for the update-required screen (set to your real link)'
    )
on conflict (key) do nothing;

create or replace function public.get_app_requirements()
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select jsonb_build_object(
        'min_build', coalesce((
            select (value #>> '{}')::int
            from public.app_settings
            where key = 'min_app_build'
        ), 0),
        'store_url', (
            select value #>> '{}'
            from public.app_settings
            where key = 'play_store_url'
        )
    );
$$;

revoke all on function public.admin_set_share_price(numeric, text, uuid) from public, anon;
revoke all on function public.get_share_report(integer) from public, anon;
revoke all on function public.get_app_requirements() from public;
grant execute on function public.admin_set_share_price(numeric, text, uuid) to authenticated;
grant execute on function public.get_share_report(integer) to authenticated;
grant execute on function public.get_app_requirements() to anon, authenticated;
