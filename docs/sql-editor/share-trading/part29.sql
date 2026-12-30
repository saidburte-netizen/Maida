-- Maida share trading deploy part 29
-- Source: supabase/migrations/20261227100500_share_holding_summary.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.get_my_share_holding_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_state public.share_state;
    v_shares bigint := 0;
    v_avg numeric(18, 2);
    v_price numeric(18, 2);
    v_value numeric(18, 2);
begin
    select coalesce(h.shares, 0) into v_shares
    from public.member_holdings as h
    where h.member_id = v_uid;
    v_shares := coalesce(v_shares, 0);

    select * into v_state from public.share_state where id = 1;
    v_price := case
        when v_state.sold_shares = 0 then v_state.offer_price
        else v_state.current_share_value
    end;
    v_value := round(v_shares * coalesce(v_price, 0), 2);

    select round(sum(l.amount) / nullif(sum(l.shares), 0), 2)
    into v_avg
    from public.share_ledger as l
    where l.member_id = v_uid
      and l.kind = 'issue'
      and l.shares > 0;

    return jsonb_build_object(
        'shares', v_shares,
        'current_value', public.format_money(v_value),
        'average_buy_price', case when v_avg is null then null
            else public.format_money(v_avg) end,
        'live_price', public.format_money(coalesce(v_price, 0)),
        'as_of', public.iso_utc(v_state.updated_at)
    );
end;
$$;

revoke all on function public.get_my_share_holding_summary()
    from public, anon;

grant execute on function public.get_my_share_holding_summary()
    to authenticated, service_role;

commit;
