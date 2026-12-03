-- Maida SACCO: maker-checker approvals, governance operations, reversals.
-- Rollback plan: docs/ROLLBACK.md#20261202090800.

begin;

-- Reversals are new linked entries. Prevent reversing the same row twice.
alter table public.cash_ledger
    add column if not exists reverses_ledger_id bigint references public.cash_ledger (id);

create unique index if not exists share_ledger_one_reversal_idx
    on public.share_ledger (reverses_ledger_id)
    where reverses_ledger_id is not null;

create unique index if not exists cash_ledger_one_reversal_idx
    on public.cash_ledger (reverses_ledger_id)
    where reverses_ledger_id is not null;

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
    v_uid uuid := public.require_staff(
        array['board_chair', 'admin']::public.app_role[]
    );
    v_existing public.approvals;
    v_approval public.approvals;
    v_response jsonb;
begin
    if p_new_price is null or p_new_price <= 0 then
        raise exception 'validation_failed: offer price must be positive';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    select * into v_existing
    from public.approvals as a
    where a.kind = 'offer_price' and a.status = 'pending';

    if found then
        if (v_existing.payload ->> 'new_price') = public.format_money(p_new_price) then
            return jsonb_build_object(
                'approval_id', v_existing.id,
                'status', v_existing.status,
                'kind', v_existing.kind,
                'new_price', v_existing.payload ->> 'new_price',
                'created_at', public.iso_utc(v_existing.created_at)
            );
        end if;
        raise exception 'validation_failed: another offer-price change is already pending';
    end if;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        payload,
        threshold_reason
    )
    values (
        'offer_price',
        'pending',
        v_uid,
        jsonb_build_object(
            'new_price', public.format_money(p_new_price),
            'reason', btrim(p_reason)
        ),
        'Offer price changes require board or admin approval.'
    )
    returning * into v_approval;

    perform public.write_audit(
        v_uid,
        'offer_price.requested',
        'approvals',
        v_approval.id::text,
        null,
        to_jsonb(v_approval),
        null
    );

    v_response := jsonb_build_object(
        'approval_id', v_approval.id,
        'status', v_approval.status,
        'kind', v_approval.kind,
        'new_price', v_approval.payload ->> 'new_price',
        'created_at', public.iso_utc(v_approval.created_at)
    );
    return v_response;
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
    v_uid uuid := public.require_staff(
        array['board_chair', 'admin']::public.app_role[]
    );
    v_existing public.approvals;
    v_approval public.approvals;
    v_response jsonb;
begin
    if p_additional is null or p_additional <= 0 then
        raise exception 'validation_failed: additional shares must be positive';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    select * into v_existing
    from public.approvals as a
    where a.kind = 'authorized_shares' and a.status = 'pending';

    if found then
        if (v_existing.payload ->> 'additional_shares')::bigint = p_additional then
            return jsonb_build_object(
                'approval_id', v_existing.id,
                'status', v_existing.status,
                'kind', v_existing.kind,
                'additional_shares', p_additional,
                'created_at', public.iso_utc(v_existing.created_at)
            );
        end if;
        raise exception 'validation_failed: another authorized-share change is already pending';
    end if;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        payload,
        threshold_reason
    )
    values (
        'authorized_shares',
        'pending',
        v_uid,
        jsonb_build_object(
            'additional_shares', p_additional,
            'reason', btrim(p_reason)
        ),
        'Authorized share changes require board or admin approval.'
    )
    returning * into v_approval;

    perform public.write_audit(
        v_uid,
        'authorized_shares.requested',
        'approvals',
        v_approval.id::text,
        null,
        to_jsonb(v_approval),
        null
    );

    v_response := jsonb_build_object(
        'approval_id', v_approval.id,
        'status', v_approval.status,
        'kind', v_approval.kind,
        'additional_shares', p_additional,
        'created_at', public.iso_utc(v_approval.created_at)
    );
    return v_response;
end;
$$;

create or replace function public.post_valuation_adjustment(
    p_delta numeric,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['board_chair', 'admin']::public.app_role[]
    );
    v_approval public.approvals;
    v_response jsonb;
begin
    if p_delta is null or p_delta = 0 then
        raise exception 'validation_failed: adjustment must be non-zero';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        payload,
        threshold_reason
    )
    values (
        'valuation_adjustment',
        'pending',
        v_uid,
        jsonb_build_object(
            'delta', public.format_money(p_delta),
            'reason', btrim(p_reason)
        ),
        'Valuation adjustments change net other assets and require approval.'
    )
    returning * into v_approval;

    perform public.write_audit(
        v_uid,
        'valuation.requested',
        'approvals',
        v_approval.id::text,
        null,
        to_jsonb(v_approval),
        null
    );

    v_response := jsonb_build_object(
        'approval_id', v_approval.id,
        'status', v_approval.status,
        'kind', v_approval.kind,
        'delta', v_approval.payload ->> 'delta',
        'created_at', public.iso_utc(v_approval.created_at)
    );
    return v_response;
end;
$$;

create or replace function public.reverse_ledger_entry(
    p_ledger_kind text,
    p_ledger_id bigint,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['treasurer', 'board_chair', 'admin']::public.app_role[]
    );
    v_approval public.approvals;
    v_exists boolean;
    v_response jsonb;
begin
    if p_ledger_kind not in ('share', 'cash') then
        raise exception 'validation_failed: ledger kind must be share or cash';
    end if;
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: reason is required';
    end if;

    if p_ledger_kind = 'share' then
        select exists (
            select 1 from public.share_ledger as l where l.id = p_ledger_id
        ) into v_exists;
    else
        select exists (
            select 1 from public.cash_ledger as l where l.id = p_ledger_id
        ) into v_exists;
    end if;

    if not v_exists then
        raise exception 'validation_failed: ledger entry not found';
    end if;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        payload,
        threshold_reason
    )
    values (
        'ledger_reversal',
        'pending',
        v_uid,
        jsonb_build_object(
            'ledger_kind', p_ledger_kind,
            'ledger_id', p_ledger_id,
            'reason', btrim(p_reason)
        ),
        'Ledger corrections are append-only reverse entries and require approval.'
    )
    returning * into v_approval;

    perform public.write_audit(
        v_uid,
        'ledger.reversal_requested',
        'approvals',
        v_approval.id::text,
        null,
        to_jsonb(v_approval),
        null
    );

    v_response := jsonb_build_object(
        'approval_id', v_approval.id,
        'status', v_approval.status,
        'kind', v_approval.kind,
        'ledger_kind', p_ledger_kind,
        'ledger_id', p_ledger_id,
        'created_at', public.iso_utc(v_approval.created_at)
    );
    return v_response;
end;
$$;

create or replace function public.list_approvals()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    );
    v_result jsonb;
begin
    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'approval_id', a.id,
                    'kind', a.kind,
                    'status', a.status,
                    'requested_by', a.requested_by,
                    'requested_by_member_no', m.member_no,
                    'requested_by_name', m.full_name,
                    'payload', a.payload,
                    'threshold_reason', a.threshold_reason,
                    'reason', a.reason,
                    'request_id', a.request_id,
                    'created_at', public.iso_utc(a.created_at),
                    'decided_at', case
                        when a.decided_at is null then null
                        else public.iso_utc(a.decided_at)
                    end,
                    'can_approve',
                        a.status = 'pending'
                        and a.requested_by <> v_uid
                        and (public.has_role('board_chair'::public.app_role) or public.has_role('admin'::public.app_role))
                )
                order by
                    case when a.status = 'pending' then 0 else 1 end,
                    a.created_at desc
            ),
            '[]'::jsonb
        )
    )
    into v_result
    from public.approvals as a
    left join public.members as m on m.id = a.requested_by;

    return v_result;
end;
$$;

create or replace function public.approve_pending(p_approval_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['board_chair', 'admin']::public.app_role[]
    );
    v_kind public.approval_kind;
    v_approval public.approvals;
    v_state public.share_state;
    v_before_state jsonb;
    v_payload jsonb;
    v_member public.members;
    v_request public.share_requests;
    v_holdings public.member_holdings;
    v_share public.share_ledger;
    v_cash public.cash_ledger;
    v_original_share public.share_ledger;
    v_original_cash public.cash_ledger;
    v_amount numeric(18, 2);
    v_delta numeric(18, 2);
    v_old_price numeric(18, 2);
    v_new_price numeric(18, 2);
    v_applied jsonb;
    v_event_type text;
    v_event_payload jsonb;
    v_after jsonb;
    v_response jsonb;
begin
    select a.kind into v_kind
    from public.approvals as a
    where a.id = p_approval_id;

    if not found then
        raise exception 'validation_failed: approval not found';
    end if;

    select * into v_state
    from public.share_state as s
    where s.id = 1
    for update;

    v_before_state := to_jsonb(v_state);

    select * into v_approval
    from public.approvals as a
    where a.id = p_approval_id
    for update;

    if v_approval.status <> 'pending' then
        raise exception 'validation_failed: approval is already %', v_approval.status;
    end if;
    if v_approval.requested_by = v_uid then
        raise exception 'forbidden: a user can never approve their own request';
    end if;

    v_payload := v_approval.payload;

    case v_kind
        when 'share_redemption' then
            select * into v_member
            from public.members as m
            where m.id = (v_payload ->> 'member_id')::uuid;

            if not found or v_member.status <> 'verified' then
                raise exception 'not_verified: member must be verified';
            end if;

            select * into v_request
            from public.share_requests as r
            where r.id = (v_payload ->> 'request_id')::uuid
            for update;

            if not found or v_request.status <> 'pending' then
                raise exception 'validation_failed: redemption request is no longer pending';
            end if;

            select * into v_holdings
            from public.member_holdings as h
            where h.member_id = v_member.id
            for update;

            if not found or v_holdings.shares < v_request.shares then
                raise exception 'validation_failed: member holds % shares but % requested',
                    coalesce(v_holdings.shares, 0), v_request.shares;
            end if;

            v_amount := round(v_request.shares * v_state.current_share_value, 2);
            if v_state.pooled_cash < v_amount then
                raise exception 'insufficient_cash: redemption needs % but pooled cash is %',
                    v_amount, v_state.pooled_cash;
            end if;

            insert into public.share_ledger (
                member_id,
                kind,
                shares,
                price_per_share,
                amount,
                ref_request_id,
                idempotency_key,
                created_by
            )
            values (
                v_member.id,
                'redeem',
                -v_request.shares,
                v_state.current_share_value,
                -v_amount,
                v_request.id,
                v_approval.id,
                v_uid
            )
            returning * into v_share;

            insert into public.cash_ledger (
                direction,
                category,
                amount,
                memo,
                ref_share_ledger_id,
                idempotency_key,
                created_by
            )
            values (
                'out',
                'share_redemption',
                v_amount,
                'Share redemption ' || v_request.id::text,
                v_share.id,
                v_approval.id,
                v_uid
            )
            returning * into v_cash;

            update public.member_holdings
            set shares = shares - v_request.shares
            where member_id = v_member.id;

            update public.share_state
            set
                sold_shares = sold_shares - v_request.shares,
                sold_value = sold_value + v_share.amount,
                pooled_cash = pooled_cash - v_cash.amount
            where id = 1;

            update public.share_requests
            set
                status = 'confirmed',
                reviewed_by = v_uid,
                reviewed_at = clock_timestamp(),
                cash_received = v_amount,
                share_ledger_id = v_share.id,
                cash_ledger_id = v_cash.id
            where id = v_request.id
            returning * into v_request;

            perform public.write_outbox(
                'cash.posted',
                jsonb_build_object(
                    'cash_ledger_id', v_cash.id,
                    'direction', v_cash.direction,
                    'category', v_cash.category,
                    'amount', public.format_money(v_cash.amount),
                    'share_ledger_id', v_share.id,
                    'posted_at', public.iso_utc(v_cash.created_at)
                )
            );

            v_event_type := 'share.redeemed';
            v_event_payload := jsonb_build_object(
                'member_id', v_member.id,
                'member_no', v_member.member_no,
                'request_id', v_request.id,
                'share_ledger_id', v_share.id,
                'shares', v_request.shares,
                'price_per_share', public.format_money(v_share.price_per_share),
                'amount', public.format_money(v_cash.amount),
                'redeemed_at', public.iso_utc(v_share.created_at)
            );
            v_applied := jsonb_build_object(
                'share_ledger_id', v_share.id,
                'cash_ledger_id', v_cash.id,
                'shares', v_request.shares,
                'amount', public.format_money(v_cash.amount)
            );

        when 'cash_outflow' then
            v_amount := (v_payload ->> 'amount')::numeric;
            if v_state.pooled_cash < v_amount then
                raise exception 'insufficient_cash: outflow needs % but pooled cash is %',
                    v_amount, v_state.pooled_cash;
            end if;

            insert into public.cash_ledger (
                direction,
                category,
                amount,
                memo,
                idempotency_key,
                created_by
            )
            values (
                'out',
                (v_payload ->> 'category')::public.cash_category,
                v_amount,
                v_payload ->> 'memo',
                v_approval.id,
                v_uid
            )
            returning * into v_cash;

            update public.share_state
            set pooled_cash = pooled_cash - v_amount
            where id = 1;

            v_event_type := 'cash.posted';
            v_event_payload := jsonb_build_object(
                'cash_ledger_id', v_cash.id,
                'direction', v_cash.direction,
                'category', v_cash.category,
                'amount', public.format_money(v_cash.amount),
                'memo', v_cash.memo,
                'posted_at', public.iso_utc(v_cash.created_at)
            );
            v_applied := jsonb_build_object(
                'cash_ledger_id', v_cash.id,
                'amount', public.format_money(v_cash.amount)
            );

        when 'offer_price' then
            v_old_price := v_state.offer_price;
            v_new_price := (v_payload ->> 'new_price')::numeric;
            if v_new_price <= 0 then
                raise exception 'validation_failed: new offer price must be positive';
            end if;

            update public.share_state
            set offer_price = v_new_price
            where id = 1;

            v_event_type := 'offer_price.changed';
            v_event_payload := jsonb_build_object(
                'old_price', public.format_money(v_old_price),
                'new_price', public.format_money(v_new_price),
                'reason', v_payload ->> 'reason',
                'changed_at', public.iso_utc(clock_timestamp())
            );
            v_applied := jsonb_build_object(
                'old_price', public.format_money(v_old_price),
                'new_price', public.format_money(v_new_price)
            );

        when 'authorized_shares' then
            v_delta := (v_payload ->> 'additional_shares')::numeric;
            if v_delta <= 0 then
                raise exception 'validation_failed: additional shares must be positive';
            end if;

            update public.share_state
            set authorized_shares = authorized_shares + v_delta::bigint
            where id = 1;

            v_event_type := 'authorized_shares.changed';
            v_event_payload := jsonb_build_object(
                'additional_shares', v_delta::bigint,
                'authorized_shares', v_state.authorized_shares + v_delta::bigint,
                'reason', v_payload ->> 'reason',
                'changed_at', public.iso_utc(clock_timestamp())
            );
            v_applied := jsonb_build_object(
                'additional_shares', v_delta::bigint,
                'authorized_shares', v_state.authorized_shares + v_delta::bigint
            );

        when 'valuation_adjustment' then
            v_delta := (v_payload ->> 'delta')::numeric;
            if v_delta = 0 then
                raise exception 'validation_failed: adjustment must be non-zero';
            end if;

            update public.share_state
            set net_other_assets = net_other_assets + v_delta
            where id = 1;

            v_event_type := 'valuation.changed';
            v_event_payload := jsonb_build_object(
                'delta', public.format_money(v_delta),
                'net_other_assets', public.format_money(v_state.net_other_assets + v_delta),
                'reason', v_payload ->> 'reason',
                'changed_at', public.iso_utc(clock_timestamp())
            );
            v_applied := jsonb_build_object(
                'delta', public.format_money(v_delta),
                'net_other_assets', public.format_money(v_state.net_other_assets + v_delta)
            );

        when 'ledger_reversal' then
            if v_payload ->> 'ledger_kind' = 'share' then
                select * into v_original_share
                from public.share_ledger as l
                where l.id = (v_payload ->> 'ledger_id')::bigint
                for update;

                if not found then
                    raise exception 'validation_failed: ledger entry not found';
                end if;
                if v_original_share.kind = 'reverse' then
                    raise exception 'validation_failed: cannot reverse a reversal';
                end if;
                if exists (
                    select 1 from public.share_ledger as l
                    where l.reverses_ledger_id = v_original_share.id
                ) then
                    raise exception 'validation_failed: ledger entry already reversed';
                end if;

                select * into v_holdings
                from public.member_holdings as h
                where h.member_id = v_original_share.member_id
                for update;

                if coalesce(v_holdings.shares, 0) - v_original_share.shares < 0 then
                    raise exception 'validation_failed: reversal would make member holdings negative';
                end if;

                insert into public.share_ledger (
                    member_id,
                    kind,
                    shares,
                    price_per_share,
                    amount,
                    ref_request_id,
                    reverses_ledger_id,
                    idempotency_key,
                    created_by
                )
                values (
                    v_original_share.member_id,
                    'reverse',
                    -v_original_share.shares,
                    v_original_share.price_per_share,
                    -v_original_share.amount,
                    v_original_share.ref_request_id,
                    v_original_share.id,
                    v_approval.id,
                    v_uid
                )
                returning * into v_share;

                update public.member_holdings
                set shares = shares - v_original_share.shares
                where member_id = v_original_share.member_id;

                update public.share_state
                set
                    sold_shares = sold_shares - v_original_share.shares,
                    sold_value = sold_value - v_original_share.amount
                where id = 1;

                v_event_type := case
                    when v_share.shares > 0 then 'share.issued'
                    else 'share.redeemed'
                end;
                v_event_payload := jsonb_build_object(
                    'member_id', v_original_share.member_id,
                    'share_ledger_id', v_share.id,
                    'reverses_ledger_id', v_original_share.id,
                    'shares', v_share.shares,
                    'amount', public.format_money(v_share.amount),
                    'reason', v_payload ->> 'reason'
                );
                v_applied := jsonb_build_object(
                    'share_ledger_id', v_share.id,
                    'reverses_ledger_id', v_original_share.id
                );
            else
                select * into v_original_cash
                from public.cash_ledger as l
                where l.id = (v_payload ->> 'ledger_id')::bigint
                for update;

                if not found then
                    raise exception 'validation_failed: ledger entry not found';
                end if;
                if exists (
                    select 1 from public.cash_ledger as l
                    where l.reverses_ledger_id = v_original_cash.id
                ) then
                    raise exception 'validation_failed: ledger entry already reversed';
                end if;

                if v_original_cash.direction = 'in' and v_state.pooled_cash < v_original_cash.amount then
                    raise exception 'insufficient_cash: reversal needs % but pooled cash is %',
                        v_original_cash.amount, v_state.pooled_cash;
                end if;

                insert into public.cash_ledger (
                    direction,
                    category,
                    amount,
                    memo,
                    payment_ref,
                    ref_share_ledger_id,
                    reverses_ledger_id,
                    idempotency_key,
                    created_by
                )
                values (
                    case
                        when v_original_cash.direction = 'in' then 'out'::public.cash_direction
                        else 'in'::public.cash_direction
                    end,
                    v_original_cash.category,
                    v_original_cash.amount,
                    'Reversal of cash ledger ' || v_original_cash.id::text,
                    v_original_cash.payment_ref,
                    v_original_cash.ref_share_ledger_id,
                    v_original_cash.id,
                    v_approval.id,
                    v_uid
                )
                returning * into v_cash;

                update public.share_state
                set pooled_cash = pooled_cash + case
                    when v_cash.direction = 'in' then v_cash.amount
                    else -v_cash.amount
                end
                where id = 1;

                v_event_type := 'cash.posted';
                v_event_payload := jsonb_build_object(
                    'cash_ledger_id', v_cash.id,
                    'reverses_ledger_id', v_original_cash.id,
                    'direction', v_cash.direction,
                    'category', v_cash.category,
                    'amount', public.format_money(v_cash.amount),
                    'reason', v_payload ->> 'reason'
                );
                v_applied := jsonb_build_object(
                    'cash_ledger_id', v_cash.id,
                    'reverses_ledger_id', v_original_cash.id
                );
            end if;
    end case;

    update public.approvals
    set
        status = 'approved',
        approved_by = v_uid,
        decided_at = clock_timestamp()
    where id = v_approval.id
    returning * into v_approval;

    v_after := jsonb_build_object(
        'approval', to_jsonb(v_approval),
        'applied', v_applied
    );

    v_state := public.commit_state_change(
        v_uid,
        'approval.approved',
        'approvals',
        v_approval.id::text,
        jsonb_build_object('approval', to_jsonb(v_approval), 'state', v_before_state),
        v_after,
        v_approval.id,
        v_event_type,
        v_event_payload
    );

    v_response := jsonb_build_object(
        'approval_id', v_approval.id,
        'status', v_approval.status,
        'kind', v_approval.kind,
        'applied', v_applied,
        'version', v_state.version,
        'decided_at', public.iso_utc(v_approval.decided_at)
    );
    return v_response;
end;
$$;

create or replace function public.reject_pending(
    p_approval_id uuid,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['board_chair', 'admin']::public.app_role[]
    );
    v_approval public.approvals;
    v_before jsonb;
    v_response jsonb;
begin
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: rejection reason is required';
    end if;

    select * into v_approval
    from public.approvals as a
    where a.id = p_approval_id
    for update;

    if not found then
        raise exception 'validation_failed: approval not found';
    end if;

    if v_approval.status <> 'pending' then
        return jsonb_build_object(
            'approval_id', v_approval.id,
            'status', v_approval.status,
            'reason', v_approval.reason,
            'decided_at', case
                when v_approval.decided_at is null then null
                else public.iso_utc(v_approval.decided_at)
            end
        );
    end if;

    if v_approval.requested_by = v_uid then
        raise exception 'forbidden: a user can never decide their own request';
    end if;

    v_before := to_jsonb(v_approval);

    update public.approvals
    set
        status = 'rejected',
        approved_by = v_uid,
        reason = btrim(p_reason),
        decided_at = clock_timestamp()
    where id = p_approval_id
    returning * into v_approval;

    if v_approval.request_id is not null then
        update public.share_requests
        set
            status = 'rejected',
            reviewed_by = v_uid,
            reviewed_at = clock_timestamp(),
            rejection_reason = btrim(p_reason)
        where id = v_approval.request_id and status = 'pending';
    end if;

    perform public.write_audit(
        v_uid,
        'approval.rejected',
        'approvals',
        v_approval.id::text,
        v_before,
        to_jsonb(v_approval),
        v_approval.id
    );

    v_response := jsonb_build_object(
        'approval_id', v_approval.id,
        'status', v_approval.status,
        'reason', v_approval.reason,
        'decided_at', public.iso_utc(v_approval.decided_at)
    );
    return v_response;
end;
$$;

grant execute on function public.set_offer_price(numeric, text) to authenticated, service_role;
grant execute on function public.increase_authorized_shares(bigint, text) to authenticated, service_role;
grant execute on function public.post_valuation_adjustment(numeric, text) to authenticated, service_role;
grant execute on function public.reverse_ledger_entry(text, bigint, text) to authenticated, service_role;
grant execute on function public.list_approvals() to authenticated, service_role;
grant execute on function public.approve_pending(uuid) to authenticated, service_role;
grant execute on function public.reject_pending(uuid, text) to authenticated, service_role;

commit;
