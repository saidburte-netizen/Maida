-- Course material RPCs. No begin/commit.
create or replace function public.add_course_material(
  p_course_id uuid,
  p_title text,
  p_file_path text,
  p_mime_type text,
  p_size_bytes bigint
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_staff(array['secretary','admin']::public.app_role[]);
  v_row public.course_materials;
begin
  if p_course_id is null then raise exception 'validation_failed: course id is required'; end if;
  if nullif(btrim(p_title),'') is null then raise exception 'validation_failed: title is required'; end if;
  if nullif(btrim(p_file_path),'') is null then raise exception 'validation_failed: file path is required'; end if;
  if p_file_path not like p_course_id::text || '/%' then
    raise exception 'validation_failed: file path must be under course folder';
  end if;
  if p_size_bytes is null or p_size_bytes <= 0 or p_size_bytes > 26214400 then
    raise exception 'validation_failed: file too large (max 25 MB)';
  end if;
  if not exists (select 1 from public.courses c where c.id = p_course_id) then
    raise exception 'validation_failed: course not found';
  end if;

  insert into public.course_materials(course_id, title, file_path, mime_type, size_bytes, uploaded_by)
  values (p_course_id, btrim(p_title), btrim(p_file_path), nullif(btrim(p_mime_type),''), p_size_bytes, v_uid)
  returning * into v_row;

  perform public.write_audit(v_uid,'course.material_added','course_materials',v_row.id::text,null,to_jsonb(v_row),null);
  return to_jsonb(v_row);
end;
$$;

create or replace function public.remove_course_material(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_staff(array['secretary','admin']::public.app_role[]);
  v_row public.course_materials;
begin
  delete from public.course_materials where id = p_id returning * into v_row;
  if not found then raise exception 'validation_failed: material not found'; end if;
  perform public.write_audit(v_uid,'course.material_removed','course_materials',v_row.id::text,to_jsonb(v_row),null,null);
  return jsonb_build_object('id', v_row.id, 'removed', true);
end;
$$;

create or replace function public.list_course_materials(p_course_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_is_staff boolean := public.is_staff();
  v_course public.courses;
begin
  select * into v_course from public.courses c where c.id = p_course_id;
  if not found then raise exception 'validation_failed: course not found'; end if;
  if not v_is_staff and v_course.status <> 'published' then
    raise exception 'forbidden: course not available';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', m.id,
      'course_id', m.course_id,
      'title', m.title,
      'file_path', m.file_path,
      'mime_type', m.mime_type,
      'size_bytes', m.size_bytes,
      'created_at', public.iso_utc(m.created_at)
    ) order by m.created_at desc)
    from public.course_materials m
    where m.course_id = p_course_id
  ), '[]'::jsonb);
end;
$$;

revoke all on function public.add_course_material(uuid, text, text, text, bigint) from public, anon;
revoke all on function public.remove_course_material(uuid) from public, anon;
revoke all on function public.list_course_materials(uuid) from public, anon;
grant execute on function public.add_course_material(uuid, text, text, text, bigint) to authenticated, service_role;
grant execute on function public.remove_course_material(uuid) to authenticated, service_role;
grant execute on function public.list_course_materials(uuid) to authenticated, service_role;
