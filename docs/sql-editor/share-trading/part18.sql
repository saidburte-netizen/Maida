-- Maida share trading deploy part 18
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.send_share_request_message(
    p_request_id uuid,
    p_body text,
    p_attachment_path text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_body text := btrim(coalesce(p_body, ''));
    v_path text := nullif(btrim(coalesce(p_attachment_path, '')), '');
    v_role text;
    v_limit integer;
    v_recent integer;
    v_message public.share_request_messages;
    v_response jsonb;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if not public.can_access_share_request(p_request_id, v_uid) then
        raise exception 'forbidden: you cannot access this share request';
    end if;
    if v_request.status in (
        'completed'::public.request_status,
        'rejected'::public.request_status,
        'cancelled'::public.request_status,
        'confirmed'::public.request_status
    ) then
        raise exception 'conflict: this share request is closed';
    end if;
    if v_body = '' and v_path is null then
        raise exception 'validation_failed: message or attachment is required';
    end if;
    if v_path is null then
        v_path := null;
    end if;
    if v_path is not null then
        if length(v_path) > 600
            or position('..' in v_path) > 0
            or v_path not like (p_request_id::text || '/%')
        then
            raise exception 'validation_failed: attachment path is invalid';
        end if;
    end if;
    if v_body = '' and v_path is not null then
        v_body := 'Attached proof';
    end if;
    if length(v_body) > 2000 then
        raise exception 'validation_failed: message is too long';
    end if;

    v_limit := least(greatest(
        coalesce(public.setting_numeric('share_message_rate_limit', 30), 30)::integer,
        1
    ), 200);
    select count(*)::integer into v_recent
    from public.share_request_messages as m
    where m.sender_id = v_uid
      and not m.is_system
      and m.created_at > clock_timestamp() - interval '10 minutes';
    if v_recent >= v_limit then
        raise exception 'rate_limited: too many messages; please wait before sending more';
    end if;

    v_role := case when v_request.member_id = v_uid then 'member' else 'staff' end;
    insert into public.share_request_messages (
        request_id, sender_id, sender_role, body, attachment_path
    )
    values (p_request_id, v_uid, v_role, v_body, v_path)
    returning * into v_message;

    perform public.write_audit(
        v_uid,
        'share.request_message_sent',
        'share_request_messages',
        v_message.id::text,
        null,
        jsonb_build_object(
            'request_id', p_request_id,
            'sender_role', v_role,
            'has_attachment', v_path is not null,
            'is_system', false
        ),
        null
    );
    perform public.write_outbox(
        'share.request_message',
        jsonb_build_object(
            'request_id', p_request_id,
            'message_id', v_message.id,
            'member_id', v_request.member_id,
            'sender_id', v_uid,
            'sender_role', v_role,
            'attachment_path', v_path,
            'created_at', public.iso_utc(v_message.created_at)
        )
    );

    if v_role = 'staff' then
        perform public.notify_user(
            v_request.member_id,
            'share.request_message',
            'New message on your share request',
            left(v_body, 160),
            jsonb_build_object(
                'request_id', p_request_id,
                'message_id', v_message.id,
                'type', v_request.type,
                'status', v_request.status
            )
        );
    elsif v_request.assigned_to is not null and v_request.assigned_to <> v_uid then
        perform public.notify_user(
            v_request.assigned_to,
            'share.request_message',
            'Member replied on a share request',
            left(v_body, 160),
            jsonb_build_object(
                'request_id', p_request_id,
                'message_id', v_message.id,
                'type', v_request.type,
                'status', v_request.status
            )
        );
    end if;

    v_response := jsonb_build_object(
        'id', v_message.id,
        'request_id', v_message.request_id,
        'sender_id', v_message.sender_id,
        'sender_role', v_message.sender_role,
        'sender_name', coalesce(
            (select nullif(sp.display_name, '') from public.staff_profiles as sp
                where sp.user_id = v_uid),
            (select nullif(m.full_name, '') from public.members as m
                where m.id = v_uid),
            case when v_role = 'staff' then 'SACCO staff' else 'Member' end
        ),
        'body', v_message.body,
        'attachment_path', v_message.attachment_path,
        'is_system', v_message.is_system,
        'created_at', public.iso_utc(v_message.created_at),
        'read_at', null
    );
    return v_response;
end;
$$;

commit;
