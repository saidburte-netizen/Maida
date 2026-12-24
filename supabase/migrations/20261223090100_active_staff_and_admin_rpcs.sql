-- Active-staff enforcement, password-admin profile fields and admin-only
-- management RPCs. Service-role helpers validate the acting admin in SQL so
-- the Edge Function cannot bypass role checks.

begin;

alter table public.staff_profiles add column if not exists email text;

-- A disabled staff account keeps its role rows for display/reactivation but
-- loses every privilege because all role helpers now require an active
-- profile. Missing profile rows default to active for legacy staff accounts.
create or replace function public.is_active_staff(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.user_id = p_user_id
          and coalesce(sp.active, true)
    );
$$;

create or replace function public.has_role(p_role public.app_role)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.user_id = auth.uid()
          and sr.role = p_role
          and coalesce(sp.active, true)
    );
$$;

create or replace function public.has_any_role(p_roles public.app_role[])
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.user_id = auth.uid()
          and sr.role = any (p_roles)
          and coalesce(sp.active, true)
    );
$$;

create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select public.is_active_staff(auth.uid());
$$;

revoke all on function public.is_active_staff(uuid) from public, anon, authenticated;
grant execute on function public.is_active_staff(uuid) to service_role;

-- The client uses staff_active to sign out a disabled staff session.
create or replace function public.get_my_profile()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_profile jsonb;
    v_roles jsonb;
begin
    select jsonb_build_object(
        'id', m.id,
        'member_no', m.member_no,
        'full_name', m.full_name,
        'phone', m.phone,
        'email', m.email,
        'town', m.town,
        'occupation', m.occupation,
        'referrer_member_no', ref.member_no,
        'id_photo_path', m.id_photo_path,
        'status', m.status,
        'external_id', m.external_id,
        'created_at', public.iso_utc(m.created_at),
        'updated_at', public.iso_utc(m.updated_at),
        'roles', coalesce(
            (
                select jsonb_agg(sr.role order by sr.role)
                from public.staff_roles as sr
                where sr.user_id = m.id
            ),
            '[]'::jsonb
        )
    )
    into v_profile
    from public.members as m
    left join public.members as ref on ref.id = m.referrer_member_id
    where m.id = v_uid;

    if v_profile is not null then
        -- Keep the v1 member key set unchanged; staff clients receive the
        -- active flag used to sign out disabled accounts.
        if exists (
            select 1 from public.staff_roles as sr where sr.user_id = v_uid
        ) then
            v_profile := v_profile || jsonb_build_object(
                'staff_active', coalesce(
                    (select sp.active from public.staff_profiles as sp
                     where sp.user_id = v_uid),
                    true
                )
            );
        end if;
        return v_profile;
    end if;

    select coalesce(jsonb_agg(sr.role order by sr.role), '[]'::jsonb)
    into v_roles
    from public.staff_roles as sr
    where sr.user_id = v_uid;

    if v_roles = '[]'::jsonb then
        return null;
    end if;

    return jsonb_build_object(
        'id', v_uid,
        'member_no', '',
        'full_name', '',
        'phone', null,
        'email', null,
        'town', null,
        'occupation', null,
        'referrer_member_no', null,
        'id_photo_path', null,
        'status', 'draft',
        'external_id', null,
        'created_at', null,
        'updated_at', null,
        'staff_active', coalesce(
            (select sp.active from public.staff_profiles as sp where sp.user_id = v_uid),
            true
        ),
        'roles', v_roles
    );
end;
$$;

-- Staff list now carries the sign-in identity fields required by the admin
-- Staff screen. Return type changed, so the function is recreated.
drop function if exists public.list_staff();
create function public.list_staff()
returns table (
    user_id uuid,
    display_name text,
    title text,
    phone text,
    email text,
    active boolean,
    roles text[],
    duties jsonb,
    last_sign_in_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(
        array['board_chair', 'control_committee', 'admin']::public.app_role[]
    );
    return query
    select sr.user_id,
           coalesce(sp.display_name, m.full_name, '(no name)'),
           sp.title,
           coalesce(sp.phone, m.phone),
           coalesce(sp.email, m.email, u.email::text),
           coalesce(sp.active, true),
           array_agg(distinct sr.role::text order by sr.role::text),
           coalesce((
               select jsonb_agg(jsonb_build_object('code', d.code, 'title', d.title)
                   order by d.title)
               from public.staff_duty_assignments as a
               join public.duties as d on d.id = a.duty_id
               where a.user_id = sr.user_id and a.ended_at is null
           ), '[]'::jsonb),
           u.last_sign_in_at
    from public.staff_roles as sr
    left join public.staff_profiles as sp on sp.user_id = sr.user_id
    left join public.members as m on m.id = sr.user_id
    left join auth.users as u on u.id = sr.user_id
    group by sr.user_id, sp.display_name, m.full_name, sp.title, sp.phone,
        m.phone, sp.email, m.email, u.email, u.last_sign_in_at, sp.active
    order by 2;
end;
$$;

-- Private guard shared by the service-role RPCs below.
create or replace function public.service_require_active_admin(p_actor uuid)
returns void
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    if p_actor is null or not exists (
        select 1
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        where sr.user_id = p_actor
          and sr.role = 'admin'::public.app_role
          and coalesce(sp.active, true)
    ) then
        raise exception 'forbidden: an active admin is required';
    end if;
end;
$$;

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
