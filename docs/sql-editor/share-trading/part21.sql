-- Maida share trading deploy part 21
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.assign_share_request(
    p_request_id uuid,
    p_assignee_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_request public.share_requests;
    v_before jsonb;
    v_name text;
begin
    if p_assignee_id is null or not public.is_active_staff(p_assignee_id) then
        raise exception 'validation_failed: assignee must be an active staff account';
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

    insert into public.share_trade_reviewers (user_id, granted_by)
    values (p_assignee_id, v_uid)
    on conflict (user_id) do nothing;

    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        assigned_to = p_assignee_id,
        status = 'in_review'::public.request_status
    where id = p_request_id
    returning * into v_request;

    perform public.write_audit(
        v_uid, 'share.request_assigned', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    perform public.write_outbox(
        'share.request_assigned',
        jsonb_build_object(
            'request_id', v_request.id,
            'assigned_to', p_assignee_id,
            'member_id', v_request.member_id
        )
    );
    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'staff',
        'Your request is now being reviewed by SACCO staff.'
    );
    perform public.notify_user(
        p_assignee_id,
        'share.request_assigned',
        'Share request assigned to you',
        format('%s request for %s shares was assigned to you by an admin.',
            v_request.type, v_request.shares_requested),
        jsonb_build_object('request_id', v_request.id, 'status', 'in_review')
    );
    perform public.notify_user(
        v_request.member_id,
        'share.request_status',
        'Share request under review',
        format('Your %s request for %s shares is now under review.',
            v_request.type, v_request.shares_requested),
        jsonb_build_object('request_id', v_request.id, 'status', 'in_review')
    );

    select coalesce(sp.display_name, m.full_name, '')
    into v_name
    from public.staff_roles as sr
    left join public.staff_profiles as sp on sp.user_id = sr.user_id
    left join public.members as m on m.id = sr.user_id
    where sr.user_id = p_assignee_id
    limit 1;

    return public.share_trade_request_json(
        v_request,
        0,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        coalesce(v_name, '')
    );
end;
$$;

commit;
