-- Maida operation roles/authorization deploy part 04
-- Source: supabase/migrations/20261223090100_active_staff_and_admin_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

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

commit;
