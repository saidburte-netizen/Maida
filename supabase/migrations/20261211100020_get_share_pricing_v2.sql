-- get_share_pricing with snapshot + lazy publish. No begin/commit.
create or replace function public.get_share_pricing()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_state public.share_state;
  v_snap public.share_price_snapshots;
  v_hours integer := 24;
  v_next timestamptz;
  v_live_price numeric(14,2);
  v_live_basis text;
  v_is_staff boolean := public.is_staff();
  v_is_verified boolean := exists (select 1 from public.members m where m.id = v_uid and m.status = 'verified');
begin
  if not (v_is_staff or v_is_verified) then
    raise exception 'not_verified: member is not verified';
  end if;

  select * into v_state from public.share_state where id = 1;
  if not found then raise exception 'server_error: share state missing'; end if;

  begin
    v_hours := greatest(1, least(168, coalesce((select (value #>> '{}')::int from public.app_settings where key='price_update_hours'), 24)));
  exception when others then
    v_hours := 24;
  end;

  if v_state.sold_shares = 0 then
    v_live_price := public.round_half_up(v_state.offer_price,2);
    v_live_basis := 'offer';
  else
    v_live_price := public.round_half_up((v_state.pooled_cash + coalesce(v_state.net_other_assets,0)) / v_state.sold_shares, 2);
    v_live_basis := 'computed';
  end if;

  select * into v_snap from public.share_price_snapshots order by published_at desc limit 1;

  if not found then
    insert into public.share_price_snapshots(price,basis,pooled_cash,net_other_assets,sold_shares,published_by,reason)
    values (v_live_price,v_live_basis,v_state.pooled_cash,coalesce(v_state.net_other_assets,0),v_state.sold_shares,v_uid,'auto_initial')
    returning * into v_snap;
  else
    v_next := v_snap.published_at + make_interval(hours => v_hours);
    if now() >= v_next then
      insert into public.share_price_snapshots(price,basis,pooled_cash,net_other_assets,sold_shares,published_by,reason)
      values (v_live_price,v_live_basis,v_state.pooled_cash,coalesce(v_state.net_other_assets,0),v_state.sold_shares,v_uid,'auto_refresh')
      returning * into v_snap;
    end if;
  end if;

  v_next := v_snap.published_at + make_interval(hours => v_hours);

  return jsonb_build_object(
    'pooled_cash', public.format_money(v_state.pooled_cash),
    'net_other_assets', public.format_money(coalesce(v_state.net_other_assets,0)),
    'sold_shares', v_state.sold_shares,
    'authorized_shares', v_state.authorized_shares,
    'available_shares', (v_state.authorized_shares - v_state.sold_shares),
    'offer_price', public.format_money(v_state.offer_price),
    'computed_price', public.format_money(v_snap.price),
    'price_basis', v_snap.basis,
    'as_of', public.iso_utc(v_snap.published_at),
    'last_published_at', public.iso_utc(v_snap.published_at),
    'next_update_at', public.iso_utc(v_next),
    'price_update_hours', v_hours,
    'live_preview_price', public.format_money(v_live_price),
    'live_preview_basis', v_live_basis,
    'snapshot_id', v_snap.id
  );
end;
$$;

revoke all on function public.get_share_pricing() from public, anon;
grant execute on function public.get_share_pricing() to authenticated;
