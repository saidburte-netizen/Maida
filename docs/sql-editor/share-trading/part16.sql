-- Maida share trading deploy part 16
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.list_my_share_requests(
    p_status text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_items jsonb;
    v_counts jsonb;
begin
    if p_status is not null and p_status not in (
        'open', 'in_review', 'approved', 'rejected', 'cancelled', 'completed'
    ) then
        raise exception 'validation_failed: unsupported request status';
    end if;

    select coalesce(jsonb_agg(
        public.share_trade_request_json(
            r,
            (
                select count(*)::integer
                from public.share_request_messages as m
                where m.request_id = r.id
                  and m.sender_role = 'staff'
                  and m.read_at is null
            ),
            m.full_name,
            m.member_no,
            coalesce(sp.display_name, am.full_name, '')
        )
        order by r.created_at desc, r.id desc
    ), '[]'::jsonb)
    into v_items
    from public.share_requests as r
    join public.members as m on m.id = r.member_id
    left join public.staff_profiles as sp on sp.user_id = r.assigned_to
    left join public.members as am on am.id = r.assigned_to
    where r.member_id = v_uid
      and r.type in ('buy', 'sell')
      and r.status in (
          'open', 'in_review', 'approved', 'rejected', 'cancelled', 'completed'
      )
      and (p_status is null or r.status::text = p_status);

    select jsonb_build_object(
        'open', count(*) filter (where r.status = 'open'),
        'in_review', count(*) filter (where r.status = 'in_review'),
        'completed', count(*) filter (where r.status = 'completed'),
        'rejected', count(*) filter (where r.status = 'rejected'),
        'cancelled', count(*) filter (where r.status = 'cancelled')
    )
    into v_counts
    from public.share_requests as r
    where r.member_id = v_uid
      and r.type in ('buy', 'sell');

    return jsonb_build_object(
        'items', v_items,
        'counts', v_counts,
        'total', jsonb_array_length(v_items)
    );
end;
$$;

create or replace function public.get_share_request_detail(p_request_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_unread integer := 0;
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

    if v_request.member_id = v_uid then
        select count(*)::integer into v_unread
        from public.share_request_messages as m
        where m.request_id = p_request_id
          and m.sender_role = 'staff'
          and m.read_at is null;
    else
        select count(*)::integer into v_unread
        from public.share_request_messages as m
        where m.request_id = p_request_id
          and m.sender_role = 'member'
          and m.read_at is null;
    end if;

    return public.share_trade_request_json(
        v_request,
        v_unread,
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
