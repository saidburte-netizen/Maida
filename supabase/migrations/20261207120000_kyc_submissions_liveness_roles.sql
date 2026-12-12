-- Maida SACCO: KYC submissions/documents, registration review RPCs, and role-permission foundation.
-- Forward-only and additive. Do not rewrite applied migrations.
-- Apply in Supabase SQL Editor in numbered parts (see docs delivery). Safe to re-run (idempotent).

begin;

-- ---------------------------------------------------------------------------
-- 1) Status/type extensions (additive)
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_type t join pg_enum e on e.enumtypid = t.oid
    where t.typname = 'member_status' and e.enumlabel = 'needs_changes'
  ) then
    alter type public.member_status add value 'needs_changes';
  end if;
end
$$;

do $$
begin
  if not exists (select 1 from pg_type where typname = 'kyc_submission_status') then
    create type public.kyc_submission_status as enum ('draft','submitted','in_review','needs_changes','approved','rejected');
  end if;
  if not exists (select 1 from pg_type where typname = 'kyc_document_type') then
    create type public.kyc_document_type as enum ('id_front','id_back','liveness_selfie');
  end if;
  if not exists (select 1 from pg_type where typname = 'kyc_document_status') then
    create type public.kyc_document_status as enum ('pending','approved','rejected');
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- 2) Tables
-- ---------------------------------------------------------------------------
create table if not exists public.members_kyc_profile (
  member_id uuid primary key references public.members (id) on delete cascade,
  date_of_birth date,
  gender text,
  id_type text,
  id_number text,
  region text,
  zone text,
  woreda text,
  kebele text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint members_kyc_profile_gender_chk check (gender is null or gender in ('male', 'female', 'other', 'prefer_not_to_say'))
);

create table if not exists public.kyc_submissions (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (id) on delete cascade,
  version integer not null default 1,
  status public.kyc_submission_status not null default 'draft',
  submitted_at timestamptz,
  decided_by uuid references public.members (id),
  decided_at timestamptz,
  decision_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint kyc_submissions_version_positive check (version > 0)
);

create index if not exists kyc_submissions_member_id_idx on public.kyc_submissions (member_id, created_at desc);
create index if not exists kyc_submissions_status_idx on public.kyc_submissions (status, created_at desc);

create table if not exists public.kyc_documents (
  id uuid primary key default gen_random_uuid(),
  submission_id uuid not null references public.kyc_submissions (id) on delete cascade,
  member_id uuid not null references public.members (id) on delete cascade,
  doc_type public.kyc_document_type not null,
  storage_path text not null,
  sha256 text,
  size_bytes bigint,
  status public.kyc_document_status not null default 'pending',
  reject_reason text,
  reviewed_by uuid references public.members (id),
  reviewed_at timestamptz,
  liveness_meta jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint kyc_documents_storage_path_chk check (storage_path like member_id::text || '/%'),
  constraint kyc_documents_size_chk check (size_bytes is null or (size_bytes > 0 and size_bytes <= 5242880))
);

create index if not exists kyc_documents_submission_idx on public.kyc_documents (submission_id, created_at desc);
create index if not exists kyc_documents_member_idx on public.kyc_documents (member_id, created_at desc);
create index if not exists kyc_documents_status_idx on public.kyc_documents (status, created_at desc);

-- Append-only history for status/decision changes (never overwritten).
create table if not exists public.kyc_submission_events (
  id bigint generated always as identity primary key,
  submission_id uuid not null references public.kyc_submissions (id) on delete cascade,
  member_id uuid not null references public.members (id) on delete cascade,
  actor_id uuid references public.members (id),
  event_type text not null,
  note text,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists kyc_submission_events_submission_idx on public.kyc_submission_events (submission_id, id desc);

-- ---------------------------------------------------------------------------
-- 3) Role-permission foundation (Phase 5)
-- ---------------------------------------------------------------------------
create table if not exists public.role_permissions (
  role public.app_role not null,
  permission text not null,
  primary key (role, permission)
);

insert into public.role_permissions (role, permission) values
  ('secretary', 'review_kyc'),
  ('secretary', 'manage_members'),
  ('secretary', 'announcements'),
  ('secretary', 'courses'),
  ('treasurer', 'post_share_ledger'),
  ('treasurer', 'confirm_share_requests'),
  ('treasurer', 'manage_liquidity'),
  ('board_chair', 'approve_price_and_liquidity'),
  ('board_chair', 'approve_role_changes'),
  ('board_chair', 'approve_large_requests'),
  ('control_committee', 'read_audit'),
  ('control_committee', 'read_reports'),
  ('control_committee', 'flag_issues'),
  ('admin', 'review_kyc'),
  ('admin', 'manage_members'),
  ('admin', 'announcements'),
  ('admin', 'courses'),
  ('admin', 'post_share_ledger'),
  ('admin', 'confirm_share_requests'),
  ('admin', 'manage_liquidity'),
  ('admin', 'approve_price_and_liquidity'),
  ('admin', 'approve_role_changes'),
  ('admin', 'approve_large_requests'),
  ('admin', 'read_audit'),
  ('admin', 'read_reports'),
  ('admin', 'flag_issues'),
  ('admin', 'manage_roles'),
  ('admin', 'manage_settings')
on conflict do nothing;

create or replace function public.has_permission(p_permission text)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.staff_roles sr
    join public.role_permissions rp on rp.role = sr.role
    where sr.user_id = auth.uid()
      and rp.permission = p_permission
  );
$$;

create or replace function public.require_permission(p_permission text)
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'forbidden: not authenticated';
  end if;
  if not public.has_permission(p_permission) then
    raise exception 'forbidden: missing permission %', p_permission;
  end if;
  return v_uid;
end;
$$;

commit;
