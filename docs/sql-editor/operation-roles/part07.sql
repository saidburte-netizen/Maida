-- Maida operation roles/authorization deploy part 07
-- Source: supabase/migrations/20261223090100_active_staff_and_admin_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.service_record_password_reset(
    p_actor uuid,
    p_target uuid,
    p_scope text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.service_require_active_admin(p_actor);
    if p_scope not in ('staff', 'member') then
        raise exception 'validation_failed: invalid password reset scope';
    end if;
    if not exists (select 1 from auth.users as u where u.id = p_target) then
        raise exception 'validation_failed: user not found';
    end if;
    perform public.write_audit(
        p_actor, 'auth.password_reset', 'auth_users', p_target::text,
        null,
        jsonb_build_object('user_id', p_target, 'scope', p_scope),
        null
    );
end;
$$;

create or replace function public.admin_search_members(
    p_query text default '',
    p_limit integer default 50
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_admin uuid := public.require_staff(array['admin']::public.app_role[]);
    v_query text := btrim(coalesce(p_query, ''));
    v_limit integer := least(greatest(coalesce(p_limit, 50), 1), 100);
    v_result jsonb;
begin
    select jsonb_build_object(
        'items',
        coalesce(jsonb_agg(jsonb_build_object(
            'id', q.id,
            'member_no', q.member_no,
            'full_name', q.full_name,
            'email', q.email,
            'phone', q.phone,
            'status', q.status,
            'roles', q.roles,
            'is_staff', jsonb_array_length(q.roles) > 0,
            'created_at', public.iso_utc(q.created_at)
        ) order by q.created_at desc), '[]'::jsonb)
    ) into v_result
    from (
        select m.id, m.member_no, m.full_name, m.email, m.phone,
               m.status, m.created_at,
               coalesce((
                   select jsonb_agg(sr.role::text order by sr.role::text)
                   from public.staff_roles as sr where sr.user_id = m.id
               ), '[]'::jsonb) as roles
        from public.members as m
        where v_query = ''
           or m.member_no ilike '%' || v_query || '%'
           or coalesce(m.full_name, '') ilike '%' || v_query || '%'
           or coalesce(m.email, '') ilike '%' || v_query || '%'
           or coalesce(m.phone, '') ilike '%' || v_query || '%'
        order by m.created_at desc
        limit v_limit
    ) as q;
    return v_result;
end;
$$;

revoke all on function public.service_require_active_admin(uuid) from public, anon, authenticated;

revoke all on function public.service_provision_staff(uuid, uuid, text, text, text, text, public.app_role) from public, anon, authenticated;

revoke all on function public.service_update_staff(uuid, uuid, text, text, text, public.app_role, boolean) from public, anon, authenticated;

revoke all on function public.service_record_password_reset(uuid, uuid, text) from public, anon, authenticated;

revoke all on function public.admin_search_members(text, integer) from public, anon;

grant execute on function public.service_require_active_admin(uuid) to service_role;

grant execute on function public.service_provision_staff(uuid, uuid, text, text, text, text, public.app_role) to service_role;

grant execute on function public.service_update_staff(uuid, uuid, text, text, text, public.app_role, boolean) to service_role;

grant execute on function public.service_record_password_reset(uuid, uuid, text) to service_role;

grant execute on function public.admin_search_members(text, integer) to authenticated, service_role;

revoke all on function public.list_staff() from public, anon, authenticated;

grant execute on function public.list_staff() to authenticated, service_role;

grant execute on function public.get_my_profile() to authenticated, service_role;

commit;
