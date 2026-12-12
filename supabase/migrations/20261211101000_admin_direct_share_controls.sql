-- Admin full authority for share controls (override maker-checker). No begin/commit.
create or replace function public.set_offer_price(
    p_new_price numeric,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['board_chair','admin']::public.app_role[]);
    v_state public.share_state;
    v_now timestamptz := now();
begin
    if p_new_price is null or p_new_price <= 0 then
        raise exception 'validation_failed: offer price must be positive';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    update public.share_state
    set offer_price = public.round_half_up(p_new_price,2),
        current_share_value = case when sold_shares = 0 then public.round_half_up(p_new_price,2) else current_share_value end,
        updated_at = v_now
    where id = 1
    returning * into v_state;
    if not found then raise exception 'server_error: share state missing'; end if;

    perform public.write_audit(v_uid,'offer_price.applied','share_state','1',null,
      jsonb_build_object('new_price', public.format_money(v_state.offer_price), 'reason', btrim(p_reason), 'applied_by_admin', true), null);

    return jsonb_build_object(
      'approval_id', gen_random_uuid(),
      'status', 'approved',
      'kind', 'offer_price',
      'new_price', public.format_money(v_state.offer_price),
      'created_at', public.iso_utc(v_now)
    );
end;
$$;

create or replace function public.increase_authorized_shares(
    p_additional bigint,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['board_chair','admin']::public.app_role[]);
    v_state public.share_state;
    v_now timestamptz := now();
begin
    if p_additional is null or p_additional <= 0 then
        raise exception 'validation_failed: additional shares must be positive';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    update public.share_state
    set authorized_shares = authorized_shares + p_additional,
        updated_at = v_now
    where id = 1
    returning * into v_state;
    if not found then raise exception 'server_error: share state missing'; end if;

    perform public.write_audit(v_uid,'authorized_shares.applied','share_state','1',null,
      jsonb_build_object('additional_shares', p_additional, 'authorized_shares', v_state.authorized_shares, 'reason', btrim(p_reason), 'applied_by_admin', true), null);

    return jsonb_build_object(
      'approval_id', gen_random_uuid(),
      'status', 'approved',
      'kind', 'authorized_shares',
      'additional_shares', p_additional,
      'created_at', public.iso_utc(v_now)
    );
end;
$$;
