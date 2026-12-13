-- Share pricing (read-only). Additive; does not change share-state v1 contract.
create or replace function public.get_share_pricing()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_state public.share_state;
  v_price numeric(18,2);
  v_basis text;
  v_is_staff boolean := public.is_staff();
  v_is_verified boolean := exists (
    select 1 from public.members m where m.id = v_uid and m.status = 'verified'
  );
begin
  if not (v_is_staff or v_is_verified) then
    raise exception 'not_verified: member is not verified';
  end if;

  select * into v_state from public.share_state where id = 1;
  if not found then
    raise exception 'server_error: share state missing';
  end if;

  if v_state.sold_shares = 0 then
    v_price := v_state.offer_price;
    v_basis := 'offer';
  else
    v_price := public.round_half_up(
      (v_state.pooled_cash + coalesce(v_state.net_other_assets, 0)) / v_state.sold_shares,
      2
    );
    v_basis := 'computed';
  end if;

  return jsonb_build_object(
    'pooled_cash', public.format_money(v_state.pooled_cash),
    'net_other_assets', public.format_money(coalesce(v_state.net_other_assets, 0)),
    'sold_shares', v_state.sold_shares,
    'authorized_shares', v_state.authorized_shares,
    'available_shares', (v_state.authorized_shares - v_state.sold_shares),
    'offer_price', public.format_money(v_state.offer_price),
    'computed_price', public.format_money(v_price),
    'price_basis', v_basis,
    'as_of', public.iso_utc(v_state.updated_at)
  );
end;
$$;

revoke all on function public.get_share_pricing() from public, anon;
grant execute on function public.get_share_pricing() to authenticated;
