-- Maida operation roles/authorization deploy part 06
-- Source: supabase/migrations/20261223090100_active_staff_and_admin_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.service_update_staff(
    p_actor uuid,
    p_user_id uuid,
    p_display_name text,
    p_title text,
    p_phone text,
    p_role public.app_role,
    p_active boolean
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_before jsonb;
    v_profile public.staff_profiles;
    v_name text := btrim(p_display_name);
    v_phone text := nullif(btrim(p_phone), '');
    v_active boolean := coalesce(p_active, true);
    v_old_role public.app_role;
    v_admin_count integer;
begin
    perform public.service_require_active_admin(p_actor);
    if not exists (
        select 1 from public.staff_roles as sr where sr.user_id = p_user_id
    ) and not exists (
        select 1 from public.staff_profiles as sp where sp.user_id = p_user_id
    ) then
        raise exception 'validation_failed: staff member not found';
    end if;
    if nullif(v_name, '') is null or length(v_name) > 160 then
        raise exception 'validation_failed: full name is required';
    end if;
    if v_phone is not null and v_phone !~ '^\+?[0-9]{9,15}$' then
        raise exception 'validation_failed: enter a valid phone number';
    end if;
    if p_user_id = p_actor and not v_active then
        raise exception 'validation_failed: you cannot disable your own account';
    end if;

    select sr.role into v_old_role
    from public.staff_roles as sr
    where sr.user_id = p_user_id
    order by (sr.role = 'admin') desc
    limit 1;

    if v_old_role = 'admin'::public.app_role
        and (not v_active or (p_role is not null and p_role <> 'admin'::public.app_role)) then
        select count(distinct sr.user_id) into v_admin_count
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.role = 'admin'::public.app_role
          and coalesce(sp.active, true);
        if v_admin_count <= 1 then
            raise exception 'validation_failed: at least one active admin is required';
        end if;
    end if;

    if p_role is not null and p_role = 'member'::public.app_role then
        raise exception 'validation_failed: choose a staff role';
    end if;

    select jsonb_build_object(
        'member', (select to_jsonb(m) from public.members as m where m.id = p_user_id),
        'roles', coalesce((
            select jsonb_agg(sr.role order by sr.role)
            from public.staff_roles as sr where sr.user_id = p_user_id
        ), '[]'::jsonb),
        'profile', (select to_jsonb(sp) from public.staff_profiles as sp
                    where sp.user_id = p_user_id)
    ) into v_before;

    -- A null role means a profile/status-only update (for example disabling
    -- staff), and passing the current role must not collapse legacy multi-role
    -- grants. Only replace the role set when the requested role actually changes.
    if p_role is not null and p_role is distinct from v_old_role then
        delete from public.staff_roles where user_id = p_user_id;
        insert into public.staff_roles (user_id, role, granted_by)
        values (p_user_id, p_role, p_actor);
    end if;

    insert into public.staff_profiles (
        user_id, display_name, title, phone, active, created_by
    ) values (
        p_user_id, v_name, nullif(btrim(p_title), ''), v_phone, v_active, p_actor
    )
    on conflict (user_id) do update
    set display_name = excluded.display_name,
        title = excluded.title,
        phone = excluded.phone,
        active = excluded.active
    returning * into v_profile;

    update public.members
    set full_name = v_name,
        phone = coalesce(v_phone, phone),
        status = case when v_active then 'verified'::public.member_status else status end,
        reviewed_by = p_actor,
        reviewed_at = clock_timestamp()
    where id = p_user_id;

    perform public.write_audit(
        p_actor, 'staff.updated', 'staff_profiles', p_user_id::text,
        v_before,
        jsonb_build_object(
            'user_id', p_user_id,
            'display_name', v_profile.display_name,
            'phone', v_profile.phone,
            'title', v_profile.title,
            'role', coalesce(p_role, v_old_role),
            'active', v_profile.active
        ),
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'display_name', v_profile.display_name,
        'email', v_profile.email,
        'phone', v_profile.phone,
        'title', v_profile.title,
        'role', coalesce(p_role, v_old_role),
        'active', v_profile.active
    );
end;
$$;

commit;
