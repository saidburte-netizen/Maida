-- Course materials RLS/storage policies. No begin/commit.
drop policy if exists course_materials_select on public.course_materials;
create policy course_materials_select on public.course_materials
for select to authenticated
using (
  public.is_staff()
  or exists (
    select 1 from public.courses as c
    where c.id = course_materials.course_id and c.status = 'published'
  )
);

drop policy if exists course_files_read on storage.objects;
create policy course_files_read on storage.objects
for select to authenticated
using (
  bucket_id = 'course-files'
  and (
    public.is_staff()
    or exists (
      select 1
      from public.course_materials as cm
      inner join public.courses as c on cm.course_id = c.id
      where cm.file_path = storage.objects.name and c.status = 'published'
    )
  )
);

drop policy if exists course_files_insert on storage.objects;
create policy course_files_insert on storage.objects
for insert to authenticated
with check (
  bucket_id = 'course-files'
  and public.is_staff()
);

drop policy if exists course_files_delete on storage.objects;
create policy course_files_delete on storage.objects
for delete to authenticated
using (
  bucket_id = 'course-files'
  and public.is_staff()
);
