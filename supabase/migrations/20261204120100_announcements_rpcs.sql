-- Maida SACCO · Part 2 of 10: announcement RPCs (member feed, staff publish). Needs: part 1.
-- Safe to re-run.
begin;

create or replace function public.list_announcements(
    p_limit integer default 20,
    p_offset integer default 0
)
returns table (
    id uuid, title text, body text, audience text, pinned boolean,
    published_at timestamptz, expires_at timestamptz, is_read boolean
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_staff boolean := public.is_staff();
    v_verified boolean;
begin
    select exists (
        select 1 from public.members as m
        where m.id = v_uid and m.status = 'verified'
    ) into v_verified;

    return query
    select a.id, a.title, a.body, a.audience, a.pinned, a.published_at,
           a.expires_at,
           exists (
               select 1 from public.announcement_reads as r
               where r.announcement_id = a.id and r.user_id = v_uid
           ) as is_read
    from public.announcements as a
    where a.status = 'published'
      and (a.expires_at is null or a.expires_at > clock_timestamp())
      and (
          (a.audience = 'staff' and v_staff)
          or (a.audience in ('members', 'all') and (v_verified or v_staff))
      )
    order by a.pinned desc, a.published_at desc
    limit least(greatest(coalesce(p_limit, 20), 1), 100)
    offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

create or replace function public.mark_announcement_read(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    insert into public.announcement_reads (announcement_id, user_id)
    values (p_id, v_uid)
    on conflict do nothing;
    return jsonb_build_object('id', p_id, 'read', true);
exception
    when foreign_key_violation then
        raise exception 'validation_failed: announcement not found';
end;
$$;

-- Staff side ---------------------------------------------------------------
create or replace function public.save_announcement(
    p_id uuid,
    p_title text,
    p_body text,
    p_audience text default 'members',
    p_pinned boolean default false,
    p_expires_at timestamptz default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'board_chair', 'admin']::public.app_role[]
    );
    v_row public.announcements;
begin
    if p_audience not in ('members', 'staff', 'all') then
        raise exception 'validation_failed: audience must be members, staff or all';
    end if;
    if p_title is null or length(trim(p_title)) = 0 then
        raise exception 'validation_failed: title is required';
    end if;
    if p_body is null or length(trim(p_body)) = 0 then
        raise exception 'validation_failed: body is required';
    end if;

    if p_id is null then
        insert into public.announcements
            (title, body, audience, pinned, expires_at, created_by, updated_by)
        values
            (trim(p_title), p_body, p_audience, coalesce(p_pinned, false),
             p_expires_at, v_uid, v_uid)
        returning * into v_row;
    else
        update public.announcements
        set title = trim(p_title), body = p_body, audience = p_audience,
            pinned = coalesce(p_pinned, false), expires_at = p_expires_at,
            updated_by = v_uid
        where id = p_id and status <> 'archived'
        returning * into v_row;
        if not found then
            raise exception 'validation_failed: announcement not found or archived';
        end if;
    end if;

    perform public.write_audit(v_uid, 'announcement.saved', 'announcements',
        v_row.id::text, null, to_jsonb(v_row), null);
    return to_jsonb(v_row);
end;
$$;

create or replace function public.publish_announcement(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'board_chair', 'admin']::public.app_role[]
    );
    v_row public.announcements;
begin
    update public.announcements
    set status = 'published',
        published_at = coalesce(published_at, clock_timestamp()),
        updated_by = v_uid
    where id = p_id and status in ('draft', 'published')
    returning * into v_row;
    if not found then
        raise exception 'validation_failed: announcement not found or archived';
    end if;
    perform public.write_audit(v_uid, 'announcement.published', 'announcements',
        v_row.id::text, null, to_jsonb(v_row), null);
    return to_jsonb(v_row);
end;
$$;

create or replace function public.archive_announcement(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'board_chair', 'admin']::public.app_role[]
    );
    v_row public.announcements;
begin
    update public.announcements
    set status = 'archived', updated_by = v_uid
    where id = p_id
    returning * into v_row;
    if not found then
        raise exception 'validation_failed: announcement not found';
    end if;
    perform public.write_audit(v_uid, 'announcement.archived', 'announcements',
        v_row.id::text, null, to_jsonb(v_row), null);
    return to_jsonb(v_row);
end;
$$;

create or replace function public.list_announcements_admin(
    p_status text default null,
    p_limit integer default 50,
    p_offset integer default 0
)
returns setof public.announcements
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(
        array['secretary', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    );
    return query
    select * from public.announcements as a
    where p_status is null or a.status = p_status
    order by a.created_at desc
    limit least(greatest(coalesce(p_limit, 50), 1), 200)
    offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

do $$
declare
    r record;
begin
    for r in
        select p.oid::regprocedure as sig
        from pg_proc as p
        join pg_namespace as n on n.oid = p.pronamespace
        where n.nspname = 'public'
          and p.proname = any (array[
              'list_announcements',
              'mark_announcement_read',
              'save_announcement',
              'publish_announcement',
              'archive_announcement',
              'list_announcements_admin'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

commit;
