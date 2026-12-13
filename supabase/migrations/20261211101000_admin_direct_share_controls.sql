-- Admin full authority for share controls (override maker-checker). No begin/commit.
-- Both RPCs must go through apply_state_change so the version, snapshot and
-- reconciliation invariants stay consistent with every other state mutation.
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
    v_before public.share_state;
    v_state public.share_state;
    v_price numeric;
    v_approval public.approvals;
begin
    if p_new_price is null or p_new_price <= 0 then
        raise exception 'validation_failed: offer price must be positive';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    v_price := public.round_half_up(p_new_price, 2);

    select * into v_before
    from public.share_state
    where id = 1
    for update;

    if not found then raise exception 'server_error: share state missing'; end if;

    update public.share_state
    set offer_price = v_price
    where id = 1;

    -- Admin-direct applies immediately, but still records an approved
    -- approval row so history and the independent ledger reconciliation see it.
    insert into public.approvals (
        kind,
        status,
        requested_by,
        approved_by,
        payload,
        threshold_reason,
        reason,
        decided_at
    )
    values (
        'offer_price',
        'approved',
        v_uid,
        null,
        jsonb_build_object(
            'new_price', public.format_money(v_price),
            'reason', btrim(p_reason)
        ),
        'Admin-direct: offer price changes apply immediately.',
        btrim(p_reason),
        clock_timestamp()
    )
    returning * into v_approval;

    v_state := public.apply_state_change(
        v_uid,
        'offer_price.applied',
        'share_state',
        '1',
        to_jsonb(v_before),
        jsonb_build_object(
            'new_price', public.format_money(v_price),
            'reason', btrim(p_reason),
            'applied_by_admin', true,
            'approval_id', v_approval.id
        ),
        null,
        'share.offer_price_applied',
        jsonb_build_object(
            'new_price', public.format_money(v_price),
            'reason', btrim(p_reason)
        )
    );

    return jsonb_build_object(
      'approval_id', v_approval.id,
      'status', 'approved',
      'kind', 'offer_price',
      'new_price', public.format_money(v_state.offer_price),
      'created_at', public.iso_utc(v_approval.created_at)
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
    v_before public.share_state;
    v_state public.share_state;
    v_authorized bigint;
    v_approval public.approvals;
begin
    if p_additional is null or p_additional <= 0 then
        raise exception 'validation_failed: additional shares must be positive';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    select * into v_before
    from public.share_state
    where id = 1
    for update;

    if not found then raise exception 'server_error: share state missing'; end if;

    v_authorized := v_before.authorized_shares + p_additional;

    update public.share_state
    set authorized_shares = v_authorized
    where id = 1;

    -- Admin-direct applies immediately, but still records an approved
    -- approval row so history and the independent ledger reconciliation see it.
    insert into public.approvals (
        kind,
        status,
        requested_by,
        approved_by,
        payload,
        threshold_reason,
        reason,
        decided_at
    )
    values (
        'authorized_shares',
        'approved',
        v_uid,
        null,
        jsonb_build_object(
            'additional_shares', p_additional,
            'reason', btrim(p_reason)
        ),
        'Admin-direct: authorized share changes apply immediately.',
        btrim(p_reason),
        clock_timestamp()
    )
    returning * into v_approval;

    v_state := public.apply_state_change(
        v_uid,
        'authorized_shares.applied',
        'share_state',
        '1',
        to_jsonb(v_before),
        jsonb_build_object(
            'additional_shares', p_additional,
            'authorized_shares', v_authorized,
            'reason', btrim(p_reason),
            'applied_by_admin', true,
            'approval_id', v_approval.id
        ),
        null,
        'share.authorized_shares_applied',
        jsonb_build_object(
            'additional_shares', p_additional,
            'authorized_shares', v_authorized,
            'reason', btrim(p_reason)
        )
    );

    return jsonb_build_object(
      'approval_id', v_approval.id,
      'status', 'approved',
      'kind', 'authorized_shares',
      'additional_shares', p_additional,
      'created_at', public.iso_utc(v_approval.created_at)
    );
end;
$$;
