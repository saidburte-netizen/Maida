-- Publish share price snapshot. No begin/commit.
create or replace function public.publish_share_price(p_reason text default 'manual')
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_state public.share_state;
  v_price numeric(14,2);
  v_basis text;
  v_snap public.share_price_snapshots;
  v_is_staff boolean := public.is_staff();
begin
  if not v_is_staff then
    -- allow lazy publish only when called internally? no; keep strict.
    raise exception 'forbidden: staff only';
  end if;

  select * into v_state from public.share_state where id = 1;
  if not found then raise exception 'server_error: share state missing'; end if;

  if v_state.sold_shares = 0 then
    v_price := public.round_half_up(v_state.offer_price, 2);
    v_basis := 'offer';
  else
    v_price := public.round_half_up((v_state.pooled_cash + coalesce(v_state.net_other_assets,0)) / v_state.sold_shares, 2);
    v_basis := 'computed';
  end if;

  insert into public.share_price_snapshots(
    price,basis,pooled_cash,net_other_assets,sold_shares,published_by,reason
  ) values (
    v_price, v_basis, v_state.pooled_cash, coalesce(v_state.net_other_assets,0), v_state.sold_shares, v_uid, nullif(btrim(p_reason),'')
  ) returning * into v_snap;

  perform public.write_audit(v_uid,'share_price.published','share_price_snapshots',v_snap.id::text,null,to_jsonb(v_snap),null);
  return to_jsonb(v_snap);
end;
$$;

revoke all on function public.publish_share_price(text) from public, anon;
grant execute on function public.publish_share_price(text) to authenticated;
