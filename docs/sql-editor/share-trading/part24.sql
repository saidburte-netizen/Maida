-- Maida share trading deploy part 24
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.reject_share_trade_request(
    p_request_id uuid,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_reason text := btrim(coalesce(p_reason, ''));
    v_before jsonb;
begin
    if v_reason = '' then
        raise exception 'validation_failed: rejection reason is required';
    end if;
    if length(v_reason) > 1000 then
        raise exception 'validation_failed: rejection reason is too long';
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
    if v_request.status = 'rejected' then
        return public.share_trade_request_json(v_request);
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        status = 'rejected'::public.request_status,
        rejection_reason = v_reason,
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        assigned_to = coalesce(assigned_to, v_uid)
    where id = p_request_id
    returning * into v_request;

    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'staff',
        format('Request rejected: %s', v_reason)
    );
    perform public.write_audit(
        v_uid, 'share.request_rejected_trade', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    perform public.write_outbox(
        'share.request_rejected',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_request.member_id,
            'reason', v_reason
        )
    );
    perform public.notify_user(
        v_request.member_id,
        'share.request_status',
        'Share request rejected',
        v_reason,
        jsonb_build_object(
            'request_id', v_request.id,
            'status', 'rejected',
            'reason', v_reason
        )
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
