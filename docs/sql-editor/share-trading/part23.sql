-- Maida share trading deploy part 23
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.set_share_request_payment_reference(
    p_request_id uuid,
    p_payment_reference text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_ref text := nullif(btrim(coalesce(p_payment_reference, '')), '');
    v_before jsonb;
begin
    if v_ref is null or length(v_ref) > 120 then
        raise exception 'validation_failed: payment reference is required and must be at most 120 characters';
    end if;
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set payment_reference = v_ref, payment_ref = v_ref
    where id = p_request_id
    returning * into v_request;
    perform public.write_audit(
        v_uid, 'share.request_payment_reference_set', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    return public.share_trade_request_json(v_request);
end;
$$;

create or replace function public.confirm_share_request_approval(
    p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_before jsonb;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    if v_request.second_confirmed_by is not null
        and v_request.second_confirmed_by <> v_uid
    then
        raise exception 'conflict: request already has a second confirmation';
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        second_confirmed_by = v_uid,
        second_confirmed_at = clock_timestamp()
    where id = p_request_id
    returning * into v_request;
    perform public.write_audit(
        v_uid, 'share.request_second_confirmed', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    return public.share_trade_request_json(
        v_request,
        0,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        ''
    );
end;
$$;

commit;
