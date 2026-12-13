-- Course materials (additive). No begin/commit.
create table if not exists public.course_materials (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses (id) on delete cascade,
  title text not null check (length(trim(title)) > 0),
  file_path text not null,
  mime_type text,
  size_bytes bigint check (size_bytes is null or (size_bytes > 0 and size_bytes <= 26214400)),
  uploaded_by uuid references auth.users (id),
  created_at timestamptz not null default now()
);
create index if not exists course_materials_course_idx on public.course_materials (course_id, created_at desc);

alter table public.course_materials enable row level security;
revoke all on public.course_materials from anon, authenticated;
grant select on public.course_materials to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'course-files',
  'course-files',
  false,
  26214400,
  array['application/pdf', 'image/jpeg', 'image/png', 'image/webp', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/vnd.openxmlformats-officedocument.presentationml.presentation', 'video/mp4']
)
on conflict (id) do nothing;
