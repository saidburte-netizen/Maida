-- Maida SACCO: repair admin course listing after the courses table moved from
-- boolean flags to a status column. Keep the app-facing shape stable.
-- Safe to re-run.

begin;

create or replace function public.list_all_courses()
returns table (
    id uuid,
    code text,
    title text,
    title_am text,
    title_om text,
    summary text,
    description text,
    category text,
    published boolean,
    archived boolean,
    created_at timestamptz,
    updated_at timestamptz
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
           c.description, c.category, c.status = 'published',
           c.status = 'archived', c.created_at, c.updated_at
    from public.courses as c
    order by (c.status = 'published') desc, c.created_at desc;
end;
$$;

revoke all on function public.list_all_courses() from public, anon, authenticated;
grant execute on function public.list_all_courses() to authenticated, service_role;

commit;
