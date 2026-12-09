-- Fix admin course list: include status + offerings so admin UI is end-to-end.
-- Forward-only repair. No begin/commit.

drop function if exists public.list_all_courses();

create or replace function public.list_all_courses()
returns table (
    course_id uuid,
    code text,
    title text,
    title_am text,
    title_om text,
    summary text,
    description text,
    category text,
    status text,
    published boolean,
    archived boolean,
    created_at timestamptz,
    updated_at timestamptz,
    offerings jsonb
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(array['secretary', 'admin']::public.app_role[]);
    return query
    select c.id, c.code, c.title, c.title_am, c.title_om, c.summary,
           c.description, c.category, c.status,
           c.status = 'published',
           c.status = 'archived',
           c.created_at, c.updated_at,
           coalesce((
               select jsonb_agg(jsonb_build_object(
                   'offering_id', o.id,
                   'title', o.title,
                   'starts_on', o.starts_on,
                   'ends_on', o.ends_on,
                   'capacity', o.capacity,
                   'seats_taken', (select count(*) from public.course_enrollments as e
                       where e.offering_id = o.id
                         and e.status in ('applied', 'approved', 'completed')),
                   'status', o.status
               ) order by o.starts_on nulls last, o.created_at)
               from public.course_offerings as o
               where o.course_id = c.id
           ), '[]'::jsonb) as offerings
    from public.courses as c
    order by (c.status = 'published') desc, c.created_at desc;
end;
$$;

revoke all on function public.list_all_courses() from public, anon, authenticated;
grant execute on function public.list_all_courses() to authenticated, service_role;
