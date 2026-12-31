-- Maida share trading deploy part 22
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.set_share_trade_reviewer(
    p_user_id uuid,
    p_enabled boolean
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
begin
    if p_user_id is null or not public.is_active_staff(p_user_id) then
        raise exception 'validation_failed: user must be an active staff account';
    end if;
    if coalesce(p_enabled, false) then
        insert into public.share_trade_reviewers (user_id, granted_by)
        values (p_user_id, v_uid)
        on conflict (user_id) do update
        set granted_by = excluded.granted_by, granted_at = clock_timestamp();
    else
        delete from public.share_trade_reviewers where user_id = p_user_id;
    end if;
    perform public.write_audit(
        v_uid,
        case when coalesce(p_enabled, false)
            then 'share.reviewer_granted' else 'share.reviewer_revoked' end,
        'share_trade_reviewers',
        p_user_id::text,
        null,
        jsonb_build_object('enabled', coalesce(p_enabled, false)),
        null
    );
    return jsonb_build_object(
        'user_id', p_user_id,
        'enabled', coalesce(p_enabled, false),
        'reviewer', public.is_share_trade_reviewer(p_user_id)
    );
end;
$$;

create or replace function public.list_share_trade_reviewers()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_response jsonb;
begin
    perform public.require_staff(array['admin']::public.app_role[]);
    select coalesce(jsonb_agg(jsonb_build_object(
        'user_id', s.user_id,
        'display_name', s.display_name,
        'email', s.email,
        'roles', s.roles,
        'active', s.active,
        'reviewer', public.is_share_trade_reviewer(s.user_id)
    ) order by s.display_name), '[]'::jsonb)
    into v_response
    from (
        select
            sr.user_id,
            coalesce(sp.display_name, m.full_name, '(no name)') as display_name,
            coalesce(sp.email, m.email, u.email::text) as email,
            array_agg(distinct sr.role::text order by sr.role::text) as roles,
            coalesce(sp.active, true) as active
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        left join public.members as m on m.id = sr.user_id
        left join auth.users as u on u.id = sr.user_id
        group by sr.user_id, sp.display_name, m.full_name, sp.email,
            m.email, u.email, sp.active
    ) as s;
    return jsonb_build_object('items', v_response);
end;
$$;

commit;
