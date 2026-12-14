-- Live share price: price_update_hours is admin-editable (0 = live, recomputed on every change).
-- Forward-only. No begin/commit.
-- Maida SACCO: admin-editable operational settings with an explicit allow-list.
-- Forward-only and additive. Does not edit an applied migration.


create or replace function public.get_admin_settings()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(array['admin']::public.app_role[]);
    return coalesce((
        select jsonb_agg(
            jsonb_build_object(
                'key', s.key,
                'value', s.value,
                'description', s.description,
                'updated_at', public.iso_utc(s.updated_at)
            )
            order by s.key
        )
        from public.app_settings as s
        where s.key in (
            'approval_threshold_etb',
            'id_rejection_retention_days',
            'kyc_required_types',
            'price_update_hours'
        )
    ), '[]'::jsonb);
end;
$$;

create or replace function public.update_setting(
    p_key text,
    p_value jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_before public.app_settings;
    v_after public.app_settings;
    v_text text;
    v_amount numeric;
    v_days integer;
    v_types text[];
    v_value jsonb;
begin
    if p_key not in (
        'approval_threshold_etb',
        'id_rejection_retention_days',
        'kyc_required_types',
        'price_update_hours'
    ) then
        raise exception 'forbidden: setting is not editable';
    end if;
    if p_value is null then
        raise exception 'validation_failed: value is required';
    end if;

    if p_key = 'approval_threshold_etb' then
        v_text := p_value #>> '{}';
        if v_text is null or v_text !~ '^-?\d+(\.\d{1,2})?$' then
            raise exception 'validation_failed: approval threshold must be a number with at most 2 decimals';
        end if;
        v_amount := v_text::numeric;
        if v_amount < 0 or v_amount > 1000000000000 then
            raise exception 'validation_failed: approval threshold is out of range';
        end if;
        v_value := to_jsonb(round(v_amount, 2));
    elsif p_key = 'price_update_hours' then
        v_text := p_value #>> '{}';
        if v_text is null or v_text !~ '^\d+$' then
            raise exception 'validation_failed: price update hours must be a whole number (0 means live)';
        end if;
        v_days := v_text::integer;
        if v_days < 0 or v_days > 168 then
            raise exception 'validation_failed: price update hours must be between 0 and 168';
        end if;
        v_value := to_jsonb(v_days);
    elsif p_key = 'id_rejection_retention_days' then
        v_text := p_value #>> '{}';
        if v_text is null or v_text !~ '^\d+$' then
            raise exception 'validation_failed: retention days must be a whole number';
        end if;
        v_days := v_text::integer;
        if v_days < 1 or v_days > 3650 then
            raise exception 'validation_failed: retention days must be between 1 and 3650';
        end if;
        v_value := to_jsonb(v_days);
    else
        if jsonb_typeof(p_value) <> 'array' then
            raise exception 'validation_failed: required KYC types must be an array';
        end if;
        select array_agg(distinct t order by t)
        into v_types
        from jsonb_array_elements_text(p_value) as t;
        if coalesce(cardinality(v_types), 0) = 0 then
            raise exception 'validation_failed: at least one required KYC type is needed';
        end if;
        if exists (
            select 1
            from unnest(v_types) as t
            where t not in ('national_id', 'kebele_id', 'passport')
        ) then
            raise exception 'validation_failed: unsupported required KYC type';
        end if;
        v_value := to_jsonb(v_types);
    end if;

    select * into v_before
    from public.app_settings as s
    where s.key = p_key
    for update;
    if not found then
        raise exception 'validation_failed: setting not found';
    end if;
    if v_before.value = v_value then
        return jsonb_build_object(
            'key', v_before.key,
            'value', v_before.value,
            'updated_at', public.iso_utc(v_before.updated_at),
            'changed', false
        );
    end if;

    update public.app_settings
    set value = v_value
    where key = p_key
    returning * into v_after;

    perform public.write_audit(
        v_uid,
        'setting.updated',
        'app_settings',
        p_key,
        jsonb_build_object('value', v_before.value),
        jsonb_build_object('value', v_after.value),
        null
    );

    return jsonb_build_object(
        'key', v_after.key,
        'value', v_after.value,
        'updated_at', public.iso_utc(v_after.updated_at),
        'changed', true
    );
end;
$$;

revoke all on function public.get_admin_settings() from public, anon;
revoke all on function public.update_setting(text, jsonb) from public, anon;
grant execute on function public.get_admin_settings() to authenticated, service_role;
grant execute on function public.update_setting(text, jsonb)
    to authenticated, service_role;

create or replace function public.share_price_live_snapshot()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_hours integer := 24;
  v_price numeric(14,2);
  v_basis text;
  v_last public.share_price_snapshots;
begin
  begin
    v_hours := coalesce((select (value #>> '{}')::int from public.app_settings where key = 'price_update_hours'), 24);
  exception when others then
    v_hours := 24;
  end;
  if v_hours <> 0 then
    return new;
  end if;
  if new.sold_shares = 0 then
    v_price := public.round_half_up(new.offer_price, 2);
    v_basis := 'offer';
  else
    v_price := public.round_half_up((new.pooled_cash + coalesce(new.net_other_assets, 0)) / new.sold_shares, 2);
    v_basis := 'computed';
  end if;
  if v_price is null or v_price <= 0 then
    return new;
  end if;
  select * into v_last from public.share_price_snapshots order by published_at desc limit 1;
  if found and v_last.price = v_price and v_last.pooled_cash = new.pooled_cash
     and v_last.net_other_assets = coalesce(new.net_other_assets, 0) and v_last.sold_shares = new.sold_shares then
    return new;
  end if;
  insert into public.share_price_snapshots (price, basis, pooled_cash, net_other_assets, sold_shares, published_by, reason)
  values (v_price, v_basis, new.pooled_cash, coalesce(new.net_other_assets, 0), new.sold_shares, auth.uid(), 'live');
  return new;
end;
$$;

revoke all on function public.share_price_live_snapshot() from public, anon, authenticated;

drop trigger if exists share_state_live_price on public.share_state;
create trigger share_state_live_price
after update on public.share_state
for each row execute function public.share_price_live_snapshot();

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
    v_hours := greatest(0, least(168, coalesce((select (value #>> '{}')::int from public.app_settings where key = 'price_update_hours'), 24)));
  exception when others then
    v_hours := 24;
  end;
  if v_state.sold_shares = 0 then
    v_live_price := public.round_half_up(v_state.offer_price, 2);
    v_live_basis := 'offer';
  else
    v_live_price := public.round_half_up((v_state.pooled_cash + coalesce(v_state.net_other_assets, 0)) / v_state.sold_shares, 2);
    v_live_basis := 'computed';
  end if;
  select * into v_snap from public.share_price_snapshots order by published_at desc limit 1;
  if v_hours = 0 then
    if not found or v_snap.price <> v_live_price or v_snap.sold_shares <> v_state.sold_shares
       or v_snap.pooled_cash <> v_state.pooled_cash then
      if v_live_price > 0 then
        insert into public.share_price_snapshots (price, basis, pooled_cash, net_other_assets, sold_shares, published_by, reason)
        values (v_live_price, v_live_basis, v_state.pooled_cash, coalesce(v_state.net_other_assets, 0), v_state.sold_shares, v_uid, 'live')
        returning * into v_snap;
      end if;
    end if;
    v_next := null;
  else
    if not found then
      insert into public.share_price_snapshots (price, basis, pooled_cash, net_other_assets, sold_shares, published_by, reason)
      values (v_live_price, v_live_basis, v_state.pooled_cash, coalesce(v_state.net_other_assets, 0), v_state.sold_shares, v_uid, 'auto_initial')
      returning * into v_snap;
    elsif now() >= v_snap.published_at + make_interval(hours => v_hours) then
      insert into public.share_price_snapshots (price, basis, pooled_cash, net_other_assets, sold_shares, published_by, reason)
      values (v_live_price, v_live_basis, v_state.pooled_cash, coalesce(v_state.net_other_assets, 0), v_state.sold_shares, v_uid, 'auto_refresh')
      returning * into v_snap;
    end if;
    v_next := v_snap.published_at + make_interval(hours => v_hours);
  end if;
  return jsonb_build_object(
    'pooled_cash', public.format_money(v_state.pooled_cash),
    'net_other_assets', public.format_money(coalesce(v_state.net_other_assets, 0)),
    'sold_shares', v_state.sold_shares,
    'authorized_shares', v_state.authorized_shares,
    'available_shares', (v_state.authorized_shares - v_state.sold_shares),
    'offer_price', public.format_money(v_state.offer_price),
    'computed_price', public.format_money(case when v_hours = 0 then v_live_price else v_snap.price end),
    'price_basis', case when v_hours = 0 then v_live_basis else v_snap.basis end,
    'as_of', public.iso_utc(case when v_hours = 0 then v_state.updated_at else v_snap.published_at end),
    'last_published_at', public.iso_utc(coalesce(v_snap.published_at, v_state.updated_at)),
    'next_update_at', case when v_next is null then null else public.iso_utc(v_next) end,
    'price_update_hours', v_hours,
    'live_mode', (v_hours = 0),
    'live_preview_price', public.format_money(v_live_price),
    'live_preview_basis', v_live_basis,
    'snapshot_id', v_snap.id
  );
end;
$$;

revoke all on function public.get_share_pricing() from public, anon;
grant execute on function public.get_share_pricing() to authenticated;

create or replace function public.list_share_price_history(p_limit integer default 60)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
begin
  if not (public.is_staff() or exists (select 1 from public.members m where m.id = v_uid and m.status = 'verified')) then
    raise exception 'not_verified: member is not verified';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'price', public.format_money(h.price),
      'basis', h.basis,
      'pooled_cash', public.format_money(h.pooled_cash),
      'sold_shares', h.sold_shares,
      'at', public.iso_utc(h.published_at),
      'reason', h.reason
    ) order by h.published_at desc)
    from (select * from public.share_price_snapshots order by published_at desc limit greatest(1, least(500, coalesce(p_limit, 60)))) h
  ), '[]'::jsonb);
end;
$$;

revoke all on function public.list_share_price_history(integer) from public, anon;
grant execute on function public.list_share_price_history(integer) to authenticated;

update public.app_settings
set value = '0'::jsonb
where key = 'price_update_hours' and value = '24'::jsonb;
