-- Maida operation roles/authorization deploy part 05
-- Source: supabase/migrations/20261223090100_active_staff_and_admin_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.service_provision_staff(
    p_actor uuid,
    p_user_id uuid,
    p_email text,
    p_phone text,
    p_display_name text,
    p_title text,
    p_role public.app_role
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_before jsonb;
    v_profile public.staff_profiles;
    v_email text := lower(nullif(btrim(p_email), ''));
    v_phone text := nullif(btrim(p_phone), '');
    v_name text := btrim(p_display_name);
begin
    perform public.service_require_active_admin(p_actor);
    if p_user_id is null or not exists (
        select 1 from auth.users as u where u.id = p_user_id
    ) then
        raise exception 'validation_failed: auth user not found';
    end if;
    if p_role is null or p_role = 'member'::public.app_role then
        raise exception 'validation_failed: choose a staff role';
    end if;
    if nullif(v_name, '') is null or length(v_name) > 160 then
        raise exception 'validation_failed: full name is required';
    end if;
    if v_email is not null and v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
        raise exception 'validation_failed: a valid email address is required';
    end if;
    if v_phone is not null and v_phone !~ '^\+?[0-9]{9,15}$' then
        raise exception 'validation_failed: enter a valid phone number';
    end if;

    select jsonb_build_object(
        'member', to_jsonb(m),
        'roles', coalesce((
            select jsonb_agg(sr.role order by sr.role)
            from public.staff_roles as sr where sr.user_id = p_user_id
        ), '[]'::jsonb),
        'profile', (select to_jsonb(sp) from public.staff_profiles as sp
                    where sp.user_id = p_user_id)
    ) into v_before
    from public.members as m where m.id = p_user_id;

    insert into public.members (
        id, full_name, email, phone, status, reviewed_by, reviewed_at, review_note
    ) values (
        p_user_id, v_name, v_email, v_phone, 'verified',
        p_actor, clock_timestamp(), 'Staff account provisioned'
    )
    on conflict (id) do update
    set full_name = excluded.full_name,
        email = coalesce(excluded.email, public.members.email),
        phone = coalesce(excluded.phone, public.members.phone),
        status = 'verified',
        reviewed_by = p_actor,
        reviewed_at = clock_timestamp(),
        review_note = 'Staff account provisioned';

    delete from public.staff_roles where user_id = p_user_id;
    insert into public.staff_roles (user_id, role, granted_by)
    values (p_user_id, p_role, p_actor);

    insert into public.staff_profiles (
        user_id, display_name, title, phone, email, active, created_by
    ) values (
        p_user_id, v_name, nullif(btrim(p_title), ''), v_phone,
        v_email, true, p_actor
    )
    on conflict (user_id) do update
    set display_name = excluded.display_name,
        title = excluded.title,
        phone = excluded.phone,
        email = excluded.email,
        active = true
    returning * into v_profile;

    perform public.write_audit(
        p_actor, 'staff.created', 'staff_profiles', p_user_id::text,
        v_before,
        jsonb_build_object(
            'user_id', p_user_id,
            'display_name', v_profile.display_name,
            'email', v_profile.email,
            'phone', v_profile.phone,
            'role', p_role,
            'active', true
        ),
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'display_name', v_profile.display_name,
        'email', v_profile.email,
        'phone', v_profile.phone,
        'title', v_profile.title,
        'role', p_role,
        'active', true
    );
end;
$$;

commit;
