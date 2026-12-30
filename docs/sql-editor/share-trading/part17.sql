-- Maida share trading deploy part 17
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.list_share_request_messages(
    p_request_id uuid,
    p_mark_read boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_items jsonb;
    v_unread integer := 0;
    v_is_member boolean;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if not public.can_access_share_request(p_request_id, v_uid) then
        raise exception 'forbidden: you cannot access this share request';
    end if;
    v_is_member := v_request.member_id = v_uid;

    if coalesce(p_mark_read, true) then
        update public.share_request_messages
        set read_at = clock_timestamp()
        where request_id = p_request_id
          and read_at is null
          and (
              (v_is_member and sender_role = 'staff')
              or (not v_is_member and sender_role = 'member')
          );
    end if;

    select count(*)::integer into v_unread
    from public.share_request_messages as m
    where m.request_id = p_request_id
      and m.read_at is null
      and (
          (v_is_member and m.sender_role = 'staff')
          or (not v_is_member and m.sender_role = 'member')
      );

    select coalesce(jsonb_agg(
        jsonb_build_object(
            'id', m.id,
            'request_id', m.request_id,
            'sender_id', m.sender_id,
            'sender_role', m.sender_role,
            'sender_name', coalesce(
                nullif(sp.display_name, ''),
                nullif(mem.full_name, ''),
                case when m.sender_role = 'staff' then 'SACCO staff' else 'Member' end
            ),
            'body', m.body,
            'attachment_path', m.attachment_path,
            'is_system', m.is_system,
            'created_at', public.iso_utc(m.created_at),
            'read_at', case when m.read_at is null then null
                else public.iso_utc(m.read_at) end
        )
        order by m.created_at asc, m.id asc
    ), '[]'::jsonb)
    into v_items
    from public.share_request_messages as m
    left join public.staff_profiles as sp on sp.user_id = m.sender_id
    left join public.members as mem on mem.id = m.sender_id
    where m.request_id = p_request_id;

    return jsonb_build_object(
        'items', v_items,
        'request_id', p_request_id,
        'unread_count', v_unread
    );
end;
$$;

commit;
