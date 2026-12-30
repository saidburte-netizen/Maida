-- Maida share trading deploy part 25
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.list_share_trade_requests(
    p_filter text default 'open',
    p_limit integer default 100
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_filter text := coalesce(p_filter, 'open');
    v_limit integer := least(greatest(coalesce(p_limit, 100), 1), 200);
    v_items jsonb;
    v_counts jsonb;
    v_unread_total integer;
begin
    if v_filter not in (
        'open', 'in_review', 'mine', 'completed', 'rejected', 'cancelled', 'all'
    ) then
        raise exception 'validation_failed: unsupported inbox filter';
    end if;

    select coalesce(jsonb_agg(
        public.share_trade_request_json(
            r,
            (
                select count(*)::integer
                from public.share_request_messages as m
                where m.request_id = r.id
                  and m.sender_role = 'member'
                  and m.read_at is null
            ),
            mem.full_name,
            mem.member_no,
            coalesce(sp.display_name, am.full_name, '')
        )
        order by
            case r.status when 'open' then 0 when 'in_review' then 1 else 2 end,
            r.created_at asc,
            r.id asc
    ), '[]'::jsonb)
    into v_items
    from (
        select *
        from public.share_requests as r
        where r.type in ('buy', 'sell')
          and (
              (v_filter = 'open' and r.status = 'open')
              or (v_filter = 'in_review' and r.status = 'in_review')
              or (v_filter = 'mine' and r.assigned_to = v_uid
                  and r.status in ('open', 'in_review'))
              or (v_filter = 'completed' and r.status = 'completed')
              or (v_filter = 'rejected' and r.status = 'rejected')
              or (v_filter = 'cancelled' and r.status = 'cancelled')
              or v_filter = 'all'
          )
        order by r.created_at asc, r.id asc
        limit v_limit
    ) as r
    join public.members as mem on mem.id = r.member_id
    left join public.staff_profiles as sp on sp.user_id = r.assigned_to
    left join public.members as am on am.id = r.assigned_to;

    select jsonb_build_object(
        'open', count(*) filter (where r.status = 'open'),
        'in_review', count(*) filter (where r.status = 'in_review'),
        'mine', count(*) filter (
            where r.assigned_to = v_uid and r.status in ('open', 'in_review')
        ),
        'completed', count(*) filter (where r.status = 'completed')
    )
    into v_counts
    from public.share_requests as r
    where r.type in ('buy', 'sell');

    select count(*)::integer into v_unread_total
    from public.share_request_messages as m
    join public.share_requests as r on r.id = m.request_id
    where m.sender_role = 'member'
      and m.read_at is null
      and r.type in ('buy', 'sell');

    return jsonb_build_object(
        'items', v_items,
        'counts', v_counts,
        'unread_total', v_unread_total,
        'filter', v_filter,
        'total', jsonb_array_length(v_items)
    );
end;
$$;

commit;
