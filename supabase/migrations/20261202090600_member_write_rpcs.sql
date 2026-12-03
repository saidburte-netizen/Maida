-- Maida SACCO: member self-service write RPCs.
-- Rollback plan: docs/ROLLBACK.md#20261202090600.

begin;

create or replace function public.complete_registration(
    p_full_name text,
    p_email text,
    p_town text,
    p_occupation text,
    p_referrer_member_no text,
    p_id_photo_path text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_member public.members;
    v_referrer public.members;
    v_before jsonb;
begin
    select * into v_member
    from public.members as m
    where m.id = v_uid
    for update;

    if not found then
        raise exception 'forbidden: member profile not found';
    end if;

    -- Registration may only be (re)submitted from draft or rejected. Any other
    -- state is already in review or final and must not be overwritten by the
    -- member; staff use review_member for those transitions.
    if v_member.status not in ('draft', 'rejected') then
        raise exception 'validation_failed: registration cannot be submitted in status %', v_member.status;
    end if;

    if nullif(btrim(p_full_name), '') is null or length(btrim(p_full_name)) < 3 then
        raise exception 'validation_failed: full name is required';
    end if;
    if v_member.phone is null or v_member.phone !~ '^\+?[0-9]{9,15}$' then
        raise exception 'validation_failed: a valid phone number is required';
    end if;
    if nullif(btrim(p_email), '') is null or p_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
        raise exception 'validation_failed: a valid email is required';
    end if;
    if nullif(btrim(p_town), '') is null then
        raise exception 'validation_failed: town is required';
    end if;
    if nullif(btrim(p_occupation), '') is null then
        raise exception 'validation_failed: occupation is required';
    end if;
    if nullif(btrim(p_id_photo_path), '') is null then
        raise exception 'validation_failed: id photo path is required';
    end if;
    if p_id_photo_path not like v_uid::text || '/%' then
        raise exception 'validation_failed: id photo must be stored under the member folder';
    end if;

    if nullif(btrim(p_referrer_member_no), '') is not null then
        select * into v_referrer
        from public.members as m
        where m.member_no = btrim(p_referrer_member_no);

        if not found then
            raise exception 'validation_failed: referrer member number not found';
        end if;
        if v_referrer.id = v_uid then
            raise exception 'validation_failed: a member cannot refer themselves';
        end if;
        if v_referrer.status <> 'verified' then
            raise exception 'validation_failed: referrer must be a verified member';
        end if;
    end if;

    v_before := to_jsonb(v_member);

    update public.members
    set
        full_name = btrim(p_full_name),
        email = lower(btrim(p_email)),
        town = btrim(p_town),
        occupation = btrim(p_occupation),
        referrer_member_id = v_referrer.id,
        id_photo_path = p_id_photo_path,
        status = 'pending_review'
    where id = v_uid
    returning * into v_member;

    perform public.write_audit(
        v_uid,
        'member.registration_completed',
        'members',
        v_uid::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    perform public.write_outbox(
        'member.registered',
        jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'registered_at', public.iso_utc(v_member.updated_at)
        )
    );

    return public.get_my_profile();
end;
$$;

create or replace function public.request_share_purchase(
    p_shares bigint,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_verified();
    v_existing jsonb;
    v_state public.share_state;
    v_request public.share_requests;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup_for(
        p_idempotency_key,
        'request_share_purchase',
        v_uid
    );
    if v_existing is not null then
        return v_existing;
    end if;

    if p_shares is null or p_shares <= 0 then
        raise exception 'validation_failed: shares must be a positive integer';
    end if;

    select * into v_state
    from public.share_state as s
    where s.id = 1;

    if p_shares > v_state.authorized_shares - v_state.sold_shares then
        raise exception 'insufficient_remaining_shares: requested % but only % remain',
            p_shares, v_state.authorized_shares - v_state.sold_shares;
    end if;

    insert into public.share_requests (
        member_id,
        kind,
        shares,
        status,
        price_per_share,
        amount,
        idempotency_key
    )
    values (
        v_uid,
        'purchase',
        p_shares,
        'pending',
        v_state.offer_price,
        round(p_shares * v_state.offer_price, 2),
        p_idempotency_key
    )
    returning * into v_request;

    perform public.write_audit(
        v_uid,
        'share.purchase_requested',
        'share_requests',
        v_request.id::text,
        null,
        to_jsonb(v_request),
        p_idempotency_key
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'status', v_request.status,
        'kind', v_request.kind,
        'shares', v_request.shares,
        'price_per_share', public.format_money(v_request.price_per_share),
        'amount', public.format_money(v_request.amount),
        'created_at', public.iso_utc(v_request.created_at)
    );

    perform public.idempotency_store(p_idempotency_key, 'request_share_purchase', v_response);

    return v_response;
end;
$$;

grant execute on function public.complete_registration(text, text, text, text, text, text)
    to authenticated, service_role;
grant execute on function public.request_share_purchase(bigint, uuid)
    to authenticated, service_role;

commit;
