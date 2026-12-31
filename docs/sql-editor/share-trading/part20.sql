-- Maida share trading deploy part 20
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.take_share_request(p_request_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_before jsonb;
    v_changed boolean := false;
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
    if v_request.assigned_to is not null
        and v_request.assigned_to <> v_uid
        and not public.has_role('admin'::public.app_role)
    then
        raise exception 'conflict: request is assigned to another reviewer';
    end if;
    begin
        v_changed := v_request.status <> 'in_review'
            or v_request.assigned_to is distinct from v_uid;
    end;
    if v_request.assigned_to is distinct from v_uid
        or v_request.status <> 'in_review'
    then
        v_before := to_jsonb(v_request);
        update public.share_requests
        set
            status = 'in_review'::public.request_status,
            assigned_to = v_uid
        where id = p_request_id
        returning * into v_request;
        perform public.write_audit(
            v_uid, 'share.request_taken', 'share_requests',
            v_request.id::text, v_before, to_jsonb(v_request), null
        );
        perform public.write_outbox(
            'share.request_taken',
            jsonb_build_object(
                'request_id', v_request.id,
                'assigned_to', v_uid,
                'member_id', v_request.member_id
            )
        );
        perform public.add_share_request_system_message(
            v_request.id, v_uid, 'staff',
            'Your request is now under review by SACCO staff.'
        );
        perform public.notify_user(
            v_request.member_id,
            'share.request_status',
            'Share request under review',
            format('Your %s request for %s shares is now under review.',
                v_request.type, v_request.shares_requested),
            jsonb_build_object(
                'request_id', v_request.id,
                'status', 'in_review'
            )
        );
    end if;
    return public.share_trade_request_json(
        v_request,
        0,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        coalesce(
            (select sp.display_name from public.staff_profiles as sp
                where sp.user_id = v_request.assigned_to),
            (select m.full_name from public.members as m
                where m.id = v_request.assigned_to),
            ''
        )
    );
end;
$$;

commit;
