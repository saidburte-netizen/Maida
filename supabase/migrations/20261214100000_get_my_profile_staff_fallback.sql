-- Staff-only accounts may have staff_roles but no members row. Return a
-- synthetic profile so the app can apply staff bypass routing. No begin/commit.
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
        'roles', v_roles
    );
end;
$$;
