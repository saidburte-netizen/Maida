-- Maida share trading deploy part 19
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.cancel_share_request(p_request_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_before jsonb;
    v_response jsonb;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.member_id <> v_uid then
        raise exception 'forbidden: only the member who owns this request can cancel it';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        status = 'cancelled'::public.request_status,
        cancelled_at = clock_timestamp()
    where id = p_request_id
    returning * into v_request;

    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'member',
        format('Request cancelled by member (%s shares).', v_request.shares_requested)
    );
    perform public.write_audit(
        v_uid, 'share.request_cancelled', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    perform public.write_outbox(
        'share.request_cancelled',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_request.member_id
        )
    );
    if v_request.assigned_to is not null and v_request.assigned_to <> v_uid then
        perform public.notify_user(
            v_request.assigned_to,
            'share.request_cancelled',
            'Share request cancelled',
            format('%s cancelled a %s request for %s shares.',
                coalesce((select m.full_name from public.members as m
                    where m.id = v_request.member_id), 'Member'),
                v_request.type, v_request.shares_requested),
            jsonb_build_object(
                'request_id', v_request.id,
                'status', 'cancelled'
            )
        );
    end if;

    v_response := public.share_trade_request_json(v_request);
    return v_response;
end;
$$;

commit;
