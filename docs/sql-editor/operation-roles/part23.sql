-- Maida operation roles/authorization deploy part 23
-- Source: supabase/migrations/20261223090400_demo_seed_helpers.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.service_seed_demo_reviewer(
    p_actor uuid,
    p_user_id uuid,
    p_full_name text,
    p_email text,
    p_phone text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_name text := btrim(p_full_name);
    v_email text := lower(nullif(btrim(p_email), ''));
    v_phone text := nullif(btrim(p_phone), '');
    v_member public.members;
    v_before jsonb;
begin
    perform public.service_require_active_admin(p_actor);
    if not exists (select 1 from auth.users where id = p_user_id) then
        raise exception 'validation_failed: reviewer auth user not found';
    end if;
    if nullif(v_name, '') is null or v_email is null then
        raise exception 'validation_failed: reviewer name and email are required';
    end if;

    select jsonb_build_object(
        'member', (select to_jsonb(m) from public.members as m where m.id = p_user_id),
        'roles', coalesce((select jsonb_agg(sr.role order by sr.role)
            from public.staff_roles as sr where sr.user_id = p_user_id), '[]'::jsonb),
        'profile', (select to_jsonb(sp) from public.staff_profiles as sp
                    where sp.user_id = p_user_id)
    ) into v_before;

    insert into public.members (
        id, full_name, email, phone, town, occupation, status,
        reviewed_by, reviewed_at, review_note
    ) values (
        p_user_id, v_name, v_email, v_phone, 'Addis Ababa',
        'Registration reviewer', 'verified', p_actor, clock_timestamp(),
        'Demo reviewer seeded'
    )
    on conflict (id) do update
    set full_name = excluded.full_name,
        email = excluded.email,
        phone = coalesce(excluded.phone, public.members.phone),
        status = 'verified',
        reviewed_by = p_actor,
        reviewed_at = clock_timestamp(),
        review_note = 'Demo reviewer seeded'
    returning * into v_member;

    delete from public.staff_roles where user_id = p_user_id;
    insert into public.staff_roles (user_id, role, granted_by)
    values (p_user_id, 'registration_reviewer', p_actor);
    update public.staff_duty_assignments
    set ended_at = clock_timestamp()
    where user_id = p_user_id and ended_at is null;

    insert into public.staff_profiles (
        user_id, display_name, title, phone, email, active, created_by
    ) values (
        p_user_id, v_name, 'Registration reviewer', v_phone, v_email, true, p_actor
    )
    on conflict (user_id) do update
    set display_name = excluded.display_name,
        title = excluded.title,
        phone = excluded.phone,
        email = excluded.email,
        active = true;

    perform public.write_audit(
        p_actor, 'demo.reviewer_seeded', 'staff_profiles', p_user_id::text,
        v_before,
        jsonb_build_object(
            'user_id', p_user_id, 'role', 'registration_reviewer',
            'active', true, 'member_no', v_member.member_no
        ),
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'member_no', v_member.member_no,
        'full_name', v_name,
        'email', v_email,
        'role', 'registration_reviewer',
        'active', true
    );
end;
$$;

commit;
