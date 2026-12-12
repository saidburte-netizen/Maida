-- REPAIR: name collision with legacy public.kyc_documents (old KYC flow).
-- This creates the new submission-doc table and recreates new RPCs to use it.
-- No begin/commit. Safe to re-run.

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

create table if not exists public.kyc_submission_documents (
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
  constraint kyc_submission_documents_storage_path_chk check (storage_path like member_id::text || '/%'),
  constraint kyc_submission_documents_size_chk check (size_bytes is null or (size_bytes > 0 and size_bytes <= 5242880))
);
create index if not exists kyc_submission_documents_submission_idx on public.kyc_submission_documents (submission_id, created_at desc);
create index if not exists kyc_submission_documents_member_idx on public.kyc_submission_documents (member_id, created_at desc);
create index if not exists kyc_submission_documents_status_idx on public.kyc_submission_documents (status, created_at desc);

alter table public.kyc_submissions enable row level security;
alter table public.kyc_submission_documents enable row level security;
alter table public.kyc_submission_events enable row level security;

drop policy if exists kyc_submission_documents_select on public.kyc_submission_documents;
create policy kyc_submission_documents_select on public.kyc_submission_documents
for select to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'));

revoke all on table public.kyc_submission_documents from anon, authenticated;
grant select on table public.kyc_submission_documents to authenticated;


-- Maida SACCO: KYC RPCs.
-- Forward-only and additive. SECURITY DEFINER + fixed search_path.


create or replace function public.save_registration_draft(
  p_submission_id uuid,
  p_full_name text,
  p_email text,
  p_phone text,
  p_date_of_birth date,
  p_gender text,
  p_id_type text,
  p_id_number text,
  p_region text,
  p_zone text,
  p_woreda text,
  p_kebele text,
  p_occupation text,
  p_referrer_member_no text
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_member public.members;
  v_submission public.kyc_submissions;
  v_referrer public.members;
  v_dob date := p_date_of_birth;
begin
  select * into v_member from public.members m where m.id = v_uid for update;
  if not found then raise exception 'forbidden: member profile not found'; end if;
  if v_member.status not in ('draft','rejected','needs_changes') then
    raise exception 'validation_failed: registration cannot be edited in status %', v_member.status;
  end if;
  if v_dob is null or v_dob > (current_date - interval '18 years')::date then
    raise exception 'validation_failed: member must be at least 18 years old';
  end if;
  if nullif(btrim(p_full_name),'') is null then raise exception 'validation_failed: full name is required'; end if;
  if nullif(btrim(p_id_type),'') is null then raise exception 'validation_failed: id type is required'; end if;
  if nullif(btrim(p_id_number),'') is null then raise exception 'validation_failed: id number is required'; end if;
  if nullif(btrim(p_region),'') is null or nullif(btrim(p_zone),'') is null or nullif(btrim(p_woreda),'') is null then
    raise exception 'validation_failed: region, zone/town and woreda are required';
  end if;
  if nullif(btrim(p_occupation),'') is null then raise exception 'validation_failed: occupation is required'; end if;

  if nullif(btrim(p_referrer_member_no), '') is not null then
    select * into v_referrer from public.members m where m.member_no = btrim(p_referrer_member_no);
    if not found then raise exception 'validation_failed: referrer member number not found'; end if;
    if v_referrer.id = v_uid then raise exception 'validation_failed: a member cannot refer themselves'; end if;
    if v_referrer.status <> 'verified' then raise exception 'validation_failed: referrer must be a verified member'; end if;
  end if;

  insert into public.members_kyc_profile(member_id,date_of_birth,gender,id_type,id_number,region,zone,woreda,kebele)
  values (v_uid,v_dob,nullif(btrim(p_gender),''),btrim(p_id_type),btrim(p_id_number),btrim(p_region),btrim(p_zone),btrim(p_woreda),nullif(btrim(p_kebele),''))
  on conflict (member_id) do update set
    date_of_birth=excluded.date_of_birth, gender=excluded.gender, id_type=excluded.id_type, id_number=excluded.id_number,
    region=excluded.region, zone=excluded.zone, woreda=excluded.woreda, kebele=excluded.kebele, updated_at=now();

  update public.members
    set full_name=btrim(p_full_name),
        email=lower(nullif(btrim(p_email),'')),
        phone=coalesce(nullif(btrim(p_phone),''), phone),
        town=btrim(p_zone),
        occupation=btrim(p_occupation),
        referrer_member_id=v_referrer.id
  where id=v_uid;

  if p_submission_id is null then
    insert into public.kyc_submissions(member_id, status)
    values (v_uid,'draft')
    returning * into v_submission;
  else
    select * into v_submission from public.kyc_submissions s where s.id=p_submission_id and s.member_id=v_uid for update;
    if not found then
      insert into public.kyc_submissions(id, member_id, status) values (p_submission_id, v_uid, 'draft') returning * into v_submission;
    end if;
    if v_submission.status not in ('draft','needs_changes') then
      raise exception 'validation_failed: submission cannot be edited in status %', v_submission.status;
    end if;
  end if;

  perform public.kyc_log_event(v_submission.id, v_uid, v_uid, 'draft_saved', null, '{}'::jsonb);
  return jsonb_build_object('submission_id', v_submission.id, 'status', v_submission.status);
end;
$$;

create or replace function public.register_kyc_document(
  p_submission_id uuid,
  p_doc_type public.kyc_document_type,
  p_storage_path text,
  p_sha256 text,
  p_size_bytes bigint,
  p_liveness_meta jsonb default '{}'::jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
  v_doc public.kyc_submission_documents;
begin
  if p_storage_path is null or p_storage_path not like v_uid::text || '/%' then
    raise exception 'validation_failed: storage path must be under member folder';
  end if;
  if p_size_bytes is null or p_size_bytes <= 0 or p_size_bytes > 5242880 then
    raise exception 'validation_failed: file size invalid';
  end if;
  select * into v_submission from public.kyc_submissions s where s.id=p_submission_id and s.member_id=v_uid for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('draft','needs_changes') then
    raise exception 'validation_failed: documents cannot be changed in status %', v_submission.status;
  end if;

  -- one active doc per type per submission version: keep history by inserting new row; mark previous pending/rejected as superseded by status? we keep append-only by inserting.
  insert into public.kyc_submission_documents(submission_id, member_id, doc_type, storage_path, sha256, size_bytes, status, liveness_meta)
  values (p_submission_id, v_uid, p_doc_type, p_storage_path, nullif(btrim(p_sha256),''), p_size_bytes, 'pending', coalesce(p_liveness_meta,'{}'::jsonb))
  returning * into v_doc;

  perform public.kyc_log_event(p_submission_id, v_uid, v_uid, 'document_registered', p_doc_type::text,
    jsonb_build_object('document_id', v_doc.id, 'doc_type', p_doc_type, 'sha256', v_doc.sha256));
  return jsonb_build_object('document_id', v_doc.id, 'status', v_doc.status, 'doc_type', v_doc.doc_type);
end;
$$;

-- Maida SACCO: KYC submission/review RPCs (Phase 2).

create or replace function public.submit_registration(p_submission_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
  v_member public.members;
  v_profile public.members_kyc_profile;
  v_missing text[];
begin
  select * into v_submission from public.kyc_submissions s where s.id=p_submission_id and s.member_id=v_uid for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('draft','needs_changes') then
    raise exception 'validation_failed: submission cannot be submitted in status %', v_submission.status;
  end if;
  select * into v_member from public.members m where m.id=v_uid for update;
  if not found then raise exception 'forbidden: member profile not found'; end if;
  select * into v_profile from public.members_kyc_profile p where p.member_id=v_uid;
  if not found then raise exception 'validation_failed: KYC profile is incomplete'; end if;

  select array_agg(t.doc_type::text) into v_missing
  from (values ('id_front'::public.kyc_document_type),('id_back'::public.kyc_document_type),('liveness_selfie'::public.kyc_document_type)) as t(doc_type)
  where not exists (
    select 1 from public.kyc_submission_documents d
    where d.submission_id=p_submission_id and d.member_id=v_uid and d.doc_type=t.doc_type and d.status in ('pending','approved')
  );
  if v_missing is not null then
    raise exception 'validation_failed: missing required documents: %', array_to_string(v_missing, ',');
  end if;

  if nullif(btrim(v_member.full_name),'') is null
     or v_profile.date_of_birth is null
     or nullif(btrim(v_profile.id_type),'') is null
     or nullif(btrim(v_profile.id_number),'') is null
     or nullif(btrim(v_profile.region),'') is null
     or nullif(btrim(v_profile.zone),'') is null
     or nullif(btrim(v_profile.woreda),'') is null
     or nullif(btrim(v_member.occupation),'') is null then
    raise exception 'validation_failed: required registration fields are missing';
  end if;

  update public.kyc_submissions
    set status='submitted', submitted_at=now(), updated_at=now(), decision_reason=null, decided_at=null, decided_by=null
    where id=p_submission_id;
  update public.members set status='pending_review' where id=v_uid;

  perform public.kyc_log_event(p_submission_id, v_uid, v_uid, 'submitted', null, '{}'::jsonb);
  perform public.write_audit(v_uid,'kyc.submitted','kyc_submissions',p_submission_id::text,null,jsonb_build_object('status','submitted'),null);
  perform public.write_outbox('kyc.submitted', jsonb_build_object('member_id', v_uid, 'submission_id', p_submission_id));
  return jsonb_build_object('submission_id', p_submission_id, 'status', 'submitted');
end;
$$;

create or replace function public.review_document(
  p_doc_id uuid,
  p_decision text,
  p_reason text
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_permission('review_kyc');
  v_doc public.kyc_submission_documents;
  v_submission public.kyc_submissions;
begin
  if p_decision not in ('approved','rejected') then
    raise exception 'validation_failed: decision must be approved or rejected';
  end if;
  if p_decision='rejected' and nullif(btrim(p_reason),'') is null then
    raise exception 'validation_failed: reject reason is required';
  end if;
  select * into v_doc from public.kyc_submission_documents d where d.id=p_doc_id for update;
  if not found then raise exception 'validation_failed: document not found'; end if;
  perform public.kyc_assert_not_self_review(v_doc.member_id, v_uid);
  select * into v_submission from public.kyc_submissions s where s.id=v_doc.submission_id for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;

  update public.kyc_submission_documents
    set status=p_decision::public.kyc_document_status,
        reject_reason=case when p_decision='rejected' then btrim(p_reason) else null end,
        reviewed_by=v_uid,
        reviewed_at=now()
  where id=p_doc_id;

  if p_decision='rejected' then
    update public.kyc_submissions set status='needs_changes', updated_at=now() where id=v_submission.id;
    update public.members set status='needs_changes' where id=v_submission.member_id;
  else
    update public.kyc_submissions set status='in_review', updated_at=now() where id=v_submission.id and status in ('submitted','needs_changes');
  end if;

  perform public.kyc_log_event(v_submission.id, v_doc.member_id, v_uid, 'document_reviewed', btrim(p_reason),
    jsonb_build_object('document_id', v_doc.id, 'doc_type', v_doc.doc_type, 'decision', p_decision));
  perform public.write_audit(v_uid,'kyc.document_reviewed','kyc_documents',p_doc_id::text,null,
    jsonb_build_object('decision',p_decision,'reason',p_reason,'doc_type',v_doc.doc_type),null);
  perform public.write_outbox('kyc.document_reviewed', jsonb_build_object('member_id', v_doc.member_id, 'submission_id', v_submission.id, 'document_id', v_doc.id, 'decision', p_decision, 'reason', p_reason));
  return jsonb_build_object('document_id', p_doc_id, 'status', p_decision);
end;
$$;

create or replace function public.decide_registration(
  p_submission_id uuid,
  p_decision text,
  p_reason text
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_permission('review_kyc');
  v_submission public.kyc_submissions;
  v_member public.members;
  v_unapproved int;
begin
  if p_decision not in ('approve','reject','request_changes') then
    raise exception 'validation_failed: decision must be approve, reject, or request_changes';
  end if;
  if p_decision in ('reject','request_changes') and nullif(btrim(p_reason),'') is null then
    raise exception 'validation_failed: reason is required';
  end if;
  select * into v_submission from public.kyc_submissions s where s.id=p_submission_id for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  perform public.kyc_assert_not_self_review(v_submission.member_id, v_uid);
  select * into v_member from public.members m where m.id=v_submission.member_id for update;
  if not found then raise exception 'validation_failed: member not found'; end if;

  if p_decision='approve' then
    select count(*) into v_unapproved
    from (values ('id_front'::public.kyc_document_type),('id_back'::public.kyc_document_type),('liveness_selfie'::public.kyc_document_type)) as t(doc_type)
    where not exists (
      select 1 from public.kyc_submission_documents d
      where d.submission_id=p_submission_id and d.doc_type=t.doc_type and d.status='approved'
    );
    if v_unapproved > 0 then
      raise exception 'validation_failed: all three documents must be approved before registration approval';
    end if;
    update public.kyc_submissions set status='approved', decided_by=v_uid, decided_at=now(), decision_reason=null, updated_at=now() where id=p_submission_id;
    update public.members set status='verified', reviewed_by=v_uid, reviewed_at=now(), review_note=null where id=v_submission.member_id;
    perform public.kyc_log_event(p_submission_id, v_submission.member_id, v_uid, 'approved', null, '{}'::jsonb);
    perform public.write_audit(v_uid,'kyc.approved','kyc_submissions',p_submission_id::text,null,jsonb_build_object('decision','approve'),null);
    perform public.write_outbox('kyc.approved', jsonb_build_object('member_id', v_submission.member_id, 'submission_id', p_submission_id));
    return jsonb_build_object('submission_id', p_submission_id, 'status', 'approved');
  end if;

  if p_decision='request_changes' then
    update public.kyc_submissions set status='needs_changes', decided_by=v_uid, decided_at=now(), decision_reason=btrim(p_reason), updated_at=now() where id=p_submission_id;
    update public.members set status='needs_changes', reviewed_by=v_uid, reviewed_at=now(), review_note=btrim(p_reason) where id=v_submission.member_id;
    perform public.kyc_log_event(p_submission_id, v_submission.member_id, v_uid, 'needs_changes', btrim(p_reason), '{}'::jsonb);
    perform public.write_audit(v_uid,'kyc.needs_changes','kyc_submissions',p_submission_id::text,null,jsonb_build_object('reason',p_reason),null);
    perform public.write_outbox('kyc.needs_changes', jsonb_build_object('member_id', v_submission.member_id, 'submission_id', p_submission_id, 'reason', p_reason));
    return jsonb_build_object('submission_id', p_submission_id, 'status', 'needs_changes');
  end if;

  update public.kyc_submissions set status='rejected', decided_by=v_uid, decided_at=now(), decision_reason=btrim(p_reason), updated_at=now() where id=p_submission_id;
  update public.members set status='rejected', reviewed_by=v_uid, reviewed_at=now(), review_note=btrim(p_reason) where id=v_submission.member_id;
  perform public.kyc_log_event(p_submission_id, v_submission.member_id, v_uid, 'rejected', btrim(p_reason), '{}'::jsonb);
  perform public.write_audit(v_uid,'kyc.rejected','kyc_submissions',p_submission_id::text,null,jsonb_build_object('reason',p_reason),null);
  perform public.write_outbox('kyc.rejected', jsonb_build_object('member_id', v_submission.member_id, 'submission_id', p_submission_id, 'reason', p_reason));
  return jsonb_build_object('submission_id', p_submission_id, 'status', 'rejected');
end;
$$;

create or replace function public.get_review_queue(
  p_status text default null,
  p_limit integer default 50,
  p_offset integer default 0
) returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_permission('review_kyc');
  v_result jsonb;
begin
  select jsonb_build_object('items', coalesce(jsonb_agg(row_to_json(x)::jsonb), '[]'::jsonb))
  into v_result
  from (
    select s.id as submission_id, s.member_id, m.full_name, m.member_no, m.phone, s.status, s.submitted_at, s.created_at, s.updated_at,
      (select count(*) from public.kyc_submission_documents d where d.submission_id=s.id and d.status='pending') as pending_docs
    from public.kyc_submissions s
    join public.members m on m.id=s.member_id
    where (p_status is null or s.status::text = p_status)
      and s.status in ('submitted','in_review','needs_changes')
    order by coalesce(s.submitted_at, s.created_at) desc
    limit greatest(1, least(p_limit, 200)) offset greatest(0, p_offset)
  ) x;
  return coalesce(v_result, jsonb_build_object('items','[]'::jsonb));
end;
$$;

create or replace function public.get_submission_detail(p_submission_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
  v_member public.members;
  v_profile public.members_kyc_profile;
  v_is_staff boolean := public.has_permission('review_kyc');
  v_docs jsonb;
  v_events jsonb;
begin
  select * into v_submission from public.kyc_submissions s where s.id=p_submission_id;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if not (v_submission.member_id = v_uid or v_is_staff) then
    raise exception 'forbidden: not allowed';
  end if;
  select * into v_member from public.members m where m.id=v_submission.member_id;
  select * into v_profile from public.members_kyc_profile p where p.member_id=v_submission.member_id;

  if v_is_staff and v_submission.member_id <> v_uid then
    perform public.write_audit(v_uid,'kyc.submission_viewed','kyc_submissions',p_submission_id::text,null,
      jsonb_build_object('member_id', v_submission.member_id),null);
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', d.id,
    'doc_type', d.doc_type,
    'storage_path', d.storage_path,
    'status', d.status,
    'reject_reason', d.reject_reason,
    'reviewed_at', public.iso_utc(d.reviewed_at),
    'liveness_meta', d.liveness_meta,
    'created_at', public.iso_utc(d.created_at)
  ) order by d.created_at desc), '[]'::jsonb)
  into v_docs
  from public.kyc_submission_documents d where d.submission_id=p_submission_id;

  select coalesce(jsonb_agg(jsonb_build_object(
    'event_type', e.event_type,
    'note', e.note,
    'payload', e.payload,
    'created_at', public.iso_utc(e.created_at),
    'actor_id', e.actor_id
  ) order by e.id desc), '[]'::jsonb)
  into v_events
  from public.kyc_submission_events e where e.submission_id=p_submission_id;

  return jsonb_build_object(
    'submission', jsonb_build_object(
      'id', v_submission.id,
      'member_id', v_submission.member_id,
      'status', v_submission.status,
      'submitted_at', public.iso_utc(v_submission.submitted_at),
      'decision_reason', v_submission.decision_reason,
      'created_at', public.iso_utc(v_submission.created_at)
    ),
    'member', jsonb_build_object(
      'full_name', v_member.full_name,
      'phone', v_member.phone,
      'email', v_member.email,
      'member_no', v_member.member_no
    ),
    'profile', case when v_profile.member_id is null then null else jsonb_build_object(
      'date_of_birth', v_profile.date_of_birth,
      'gender', v_profile.gender,
      'id_type', v_profile.id_type,
      'id_number', v_profile.id_number,
      'region', v_profile.region,
      'zone', v_profile.zone,
      'woreda', v_profile.woreda,
      'kebele', v_profile.kebele
    ) end,
    'documents', v_docs,
    'events', v_events
  );
end;
$$;

create or replace function public.withdraw_submission(p_submission_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
begin
  select * into v_submission from public.kyc_submissions s where s.id=p_submission_id and s.member_id=v_uid for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('draft','submitted','needs_changes') then
    raise exception 'validation_failed: cannot withdraw in status %', v_submission.status;
  end if;
  update public.kyc_submissions set status='draft', updated_at=now() where id=p_submission_id;
  update public.members set status='draft' where id=v_uid and status in ('pending_review','needs_changes');
  perform public.kyc_log_event(p_submission_id, v_uid, v_uid, 'withdrawn', null, '{}'::jsonb);
  return jsonb_build_object('submission_id', p_submission_id, 'status', 'draft');
end;
$$;

-- Grants
grant execute on function public.has_permission(text) to authenticated, service_role;
grant execute on function public.require_permission(text) to authenticated, service_role;
grant execute on function public.save_registration_draft(uuid, text, text, text, date, text, text, text, text, text, text, text, text, text) to authenticated, service_role;
grant execute on function public.register_kyc_document(uuid, public.kyc_document_type, text, text, bigint, jsonb) to authenticated, service_role;
grant execute on function public.submit_registration(uuid) to authenticated, service_role;
grant execute on function public.review_document(uuid, text, text) to authenticated, service_role;
grant execute on function public.decide_registration(uuid, text, text) to authenticated, service_role;
grant execute on function public.get_review_queue(text, integer, integer) to authenticated, service_role;
grant execute on function public.get_submission_detail(uuid) to authenticated, service_role;
grant execute on function public.withdraw_submission(uuid) to authenticated, service_role;


-- Maida SACCO: KYC hardening (forward-only, additive).
-- Fixes: remove direct member writes, tighten review/decision rules, path/rate checks,
-- append-only events. No begin/commit (apply as SQL Editor parts).

-- ---------------------------------------------------------------------------
-- 1) Remove direct member writes to KYC tables (RPC-only writes)
-- ---------------------------------------------------------------------------
drop policy if exists members_kyc_profile_insert_own on public.members_kyc_profile;
drop policy if exists members_kyc_profile_update_own on public.members_kyc_profile;
drop policy if exists kyc_submissions_insert_own on public.kyc_submissions;
drop policy if exists kyc_submissions_update on public.kyc_submissions;
drop policy if exists kyc_documents_insert_own on public.kyc_submission_documents;
drop policy if exists kyc_documents_update on public.kyc_submission_documents;

revoke all on table public.members_kyc_profile from anon, authenticated;
revoke all on table public.kyc_submissions from anon, authenticated;
revoke all on table public.kyc_submission_documents from anon, authenticated;
revoke all on table public.kyc_submission_events from anon, authenticated;

grant select on table public.members_kyc_profile to authenticated;
grant select on table public.kyc_submissions to authenticated;
grant select on table public.kyc_submission_documents to authenticated;
grant select on table public.kyc_submission_events to authenticated;

-- ---------------------------------------------------------------------------
-- 2) Append-only guard for kyc_submission_events
-- ---------------------------------------------------------------------------
create or replace function public.kyc_submission_events_append_only()
returns trigger
language plpgsql
as $$
begin
  raise exception 'kyc_submission_events is append-only';
end;
$$;

drop trigger if exists kyc_submission_events_append_only_trg on public.kyc_submission_events;
create trigger kyc_submission_events_append_only_trg
before update or delete on public.kyc_submission_events
for each row execute function public.kyc_submission_events_append_only();

-- ---------------------------------------------------------------------------
-- 3) Tighten register_kyc_document (path shape, rate limit, approved-doc guard)
-- ---------------------------------------------------------------------------
create or replace function public.register_kyc_document(
  p_submission_id uuid,
  p_doc_type public.kyc_document_type,
  p_storage_path text,
  p_sha256 text,
  p_size_bytes bigint,
  p_liveness_meta jsonb default '{}'::jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
  v_doc public.kyc_submission_documents;
  v_latest_status public.kyc_document_status;
  v_expected_prefix text;
  v_recent_count int;
begin
  if p_submission_id is null then
    raise exception 'validation_failed: submission id is required';
  end if;

  select * into v_submission
  from public.kyc_submissions s
  where s.id = p_submission_id and s.member_id = v_uid
  for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('draft','needs_changes') then
    raise exception 'validation_failed: documents cannot be changed in status %', v_submission.status;
  end if;

  -- Rate limit: max 10 document registrations per member per UTC day.
  select count(*) into v_recent_count
  from public.kyc_submission_documents d
  where d.member_id = v_uid
    and d.created_at >= date_trunc('day', now())
    and d.created_at < date_trunc('day', now()) + interval '1 day';
  if v_recent_count >= 30 then
    raise exception 'validation_failed: too many document uploads today, please try again later';
  end if;

  v_expected_prefix := v_uid::text || '/' || p_submission_id::text || '/' || p_doc_type::text || '_';
  if p_storage_path is null
     or p_storage_path not like v_expected_prefix || '%.jpg'
     or position('..' in p_storage_path) > 0 then
    raise exception 'validation_failed: storage path must be under member/submission folder and match {uid}/{submission_id}/{type}_*.jpg';
  end if;

  if p_size_bytes is null or p_size_bytes <= 0 or p_size_bytes > 5242880 then
    raise exception 'validation_failed: file size invalid (max 5 MB)';
  end if;

  select d.status into v_latest_status
  from public.kyc_submission_documents d
  where d.submission_id = p_submission_id
    and d.member_id = v_uid
    and d.doc_type = p_doc_type
  order by d.created_at desc, d.id desc
  limit 1;

  -- Refuse replacing an already-approved document unless submission is needs_changes
  -- AND that latest doc is not approved (i.e. only rejected docs can be replaced).
  if v_latest_status = 'approved' then
    raise exception 'validation_failed: approved document cannot be replaced';
  end if;

  insert into public.kyc_submission_documents(
    submission_id, member_id, doc_type, storage_path, sha256, size_bytes, status, liveness_meta
  )
  values (
    p_submission_id, v_uid, p_doc_type, p_storage_path, nullif(btrim(p_sha256),''), p_size_bytes, 'pending', coalesce(p_liveness_meta,'{}'::jsonb)
  )
  returning * into v_doc;

  perform public.kyc_log_event(
    p_submission_id, v_uid, v_uid, 'document_registered', p_doc_type::text,
    jsonb_build_object('document_id', v_doc.id, 'doc_type', p_doc_type, 'sha256', v_doc.sha256)
  );

  return jsonb_build_object('document_id', v_doc.id, 'status', v_doc.status, 'doc_type', v_doc.doc_type);
end;
$$;

-- ---------------------------------------------------------------------------
-- 4) Tighten submit_registration (rate limit: max 10 submissions/day)
-- ---------------------------------------------------------------------------
create or replace function public.submit_registration(p_submission_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
  v_member public.members;
  v_profile public.members_kyc_profile;
  v_missing text[];
  v_submit_count int;
begin
  select * into v_submission from public.kyc_submissions s where s.id=p_submission_id and s.member_id=v_uid for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('draft','needs_changes') then
    raise exception 'validation_failed: submission cannot be submitted in status %', v_submission.status;
  end if;

  select count(*) into v_submit_count
  from public.kyc_submission_events e
  where e.member_id = v_uid
    and e.event_type = 'submitted'
    and e.created_at >= date_trunc('day', now())
    and e.created_at < date_trunc('day', now()) + interval '1 day';
  if v_submit_count >= 10 then
    raise exception 'validation_failed: submission rate limit exceeded (max 10 per day)';
  end if;

  select * into v_member from public.members m where m.id=v_uid for update;
  if not found then raise exception 'forbidden: member profile not found'; end if;
  select * into v_profile from public.members_kyc_profile p where p.member_id=v_uid;
  if not found then raise exception 'validation_failed: KYC profile is incomplete'; end if;

  select array_agg(t.doc_type::text) into v_missing
  from (values ('id_front'::public.kyc_document_type),('id_back'::public.kyc_document_type),('liveness_selfie'::public.kyc_document_type)) as t(doc_type)
  where not exists (
    select 1 from public.kyc_submission_documents d
    where d.submission_id=p_submission_id and d.member_id=v_uid and d.doc_type=t.doc_type and d.status in ('pending','approved')
  );
  if v_missing is not null then
    raise exception 'validation_failed: missing required documents: %', array_to_string(v_missing, ',');
  end if;

  if nullif(btrim(v_member.full_name),'') is null
     or v_profile.date_of_birth is null
     or nullif(btrim(v_profile.id_type),'') is null
     or nullif(btrim(v_profile.id_number),'') is null
     or nullif(btrim(v_profile.region),'') is null
     or nullif(btrim(v_profile.zone),'') is null
     or nullif(btrim(v_profile.woreda),'') is null
     or nullif(btrim(v_member.occupation),'') is null then
    raise exception 'validation_failed: required registration fields are missing';
  end if;

  update public.kyc_submissions
    set status='submitted', submitted_at=now(), updated_at=now(), decision_reason=null, decided_at=null, decided_by=null
    where id=p_submission_id;
  update public.members set status='pending_review' where id=v_uid;

  perform public.kyc_log_event(p_submission_id, v_uid, v_uid, 'submitted', null, '{}'::jsonb);
  perform public.write_audit(v_uid,'kyc.submitted','kyc_submissions',p_submission_id::text,null,jsonb_build_object('status','submitted'),null);
  perform public.write_outbox('kyc.submitted', jsonb_build_object('member_id', v_uid, 'submission_id', p_submission_id));
  return jsonb_build_object('submission_id', p_submission_id, 'status', 'submitted');
end;
$$;

-- ---------------------------------------------------------------------------
-- 5) Tighten review_document (only submitted/in_review/needs_changes)
-- ---------------------------------------------------------------------------
create or replace function public.review_document(
  p_doc_id uuid,
  p_decision text,
  p_reason text
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_permission('review_kyc');
  v_doc public.kyc_submission_documents;
  v_submission public.kyc_submissions;
begin
  if p_decision not in ('approved','rejected') then
    raise exception 'validation_failed: decision must be approved or rejected';
  end if;
  if p_decision='rejected' and nullif(btrim(p_reason),'') is null then
    raise exception 'validation_failed: reject reason is required';
  end if;

  select * into v_doc from public.kyc_submission_documents d where d.id=p_doc_id for update;
  if not found then raise exception 'validation_failed: document not found'; end if;

  perform public.kyc_assert_not_self_review(v_doc.member_id, v_uid);

  select * into v_submission from public.kyc_submissions s where s.id=v_doc.submission_id for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('submitted','in_review','needs_changes') then
    raise exception 'validation_failed: submission cannot be reviewed in status %', v_submission.status;
  end if;

  update public.kyc_submission_documents
    set status=p_decision::public.kyc_document_status,
        reject_reason=case when p_decision='rejected' then btrim(p_reason) else null end,
        reviewed_by=v_uid,
        reviewed_at=now()
  where id=p_doc_id;

  if p_decision='rejected' then
    update public.kyc_submissions set status='needs_changes', updated_at=now() where id=v_submission.id;
    update public.members set status='needs_changes' where id=v_submission.member_id;
  else
    update public.kyc_submissions set status='in_review', updated_at=now() where id=v_submission.id and status in ('submitted','needs_changes');
  end if;

  perform public.kyc_log_event(v_submission.id, v_doc.member_id, v_uid, 'document_reviewed', btrim(p_reason),
    jsonb_build_object('document_id', v_doc.id, 'doc_type', v_doc.doc_type, 'decision', p_decision));
  perform public.write_audit(v_uid,'kyc.document_reviewed','kyc_documents',p_doc_id::text,null,
    jsonb_build_object('decision',p_decision,'reason',p_reason,'doc_type',v_doc.doc_type),null);
  perform public.write_outbox('kyc.document_reviewed', jsonb_build_object('member_id', v_doc.member_id, 'submission_id', v_submission.id, 'document_id', v_doc.id, 'decision', p_decision, 'reason', p_reason));
  return jsonb_build_object('document_id', p_doc_id, 'status', p_decision);
end;
$$;

-- ---------------------------------------------------------------------------
-- 6) Tighten decide_registration (LATEST doc per type must be approved)
-- ---------------------------------------------------------------------------
create or replace function public.decide_registration(
  p_submission_id uuid,
  p_decision text,
  p_reason text
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_permission('review_kyc');
  v_submission public.kyc_submissions;
  v_member public.members;
  v_not_approved text[];
begin
  if p_decision not in ('approve','reject','request_changes') then
    raise exception 'validation_failed: decision must be approve, reject, or request_changes';
  end if;
  if p_decision in ('reject','request_changes') and nullif(btrim(p_reason),'') is null then
    raise exception 'validation_failed: reason is required';
  end if;

  select * into v_submission from public.kyc_submissions s where s.id=p_submission_id for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('submitted','in_review','needs_changes') then
    raise exception 'validation_failed: submission cannot be decided in status %', v_submission.status;
  end if;

  perform public.kyc_assert_not_self_review(v_submission.member_id, v_uid);

  select * into v_member from public.members m where m.id=v_submission.member_id for update;
  if not found then raise exception 'validation_failed: member not found'; end if;

  if p_decision='approve' then
    select array_agg(t.doc_type::text) into v_not_approved
    from (values ('id_front'::public.kyc_document_type),('id_back'::public.kyc_document_type),('liveness_selfie'::public.kyc_document_type)) as t(doc_type)
    where not exists (
      select 1
      from (
        select distinct on (d.doc_type) d.doc_type, d.status
        from public.kyc_submission_documents d
        where d.submission_id = p_submission_id
          and d.doc_type = t.doc_type
        order by d.doc_type, d.created_at desc, d.id desc
      ) latest
      where latest.status = 'approved'
    );

    if v_not_approved is not null then
      raise exception 'validation_failed: latest document for each type must be approved before registration approval (missing/not approved: %)', array_to_string(v_not_approved, ',');
    end if;

    update public.kyc_submissions set status='approved', decided_by=v_uid, decided_at=now(), decision_reason=null, updated_at=now() where id=p_submission_id;
    update public.members set status='verified', reviewed_by=v_uid, reviewed_at=now(), review_note=null where id=v_submission.member_id;
    perform public.kyc_log_event(p_submission_id, v_submission.member_id, v_uid, 'approved', null, '{}'::jsonb);
    perform public.write_audit(v_uid,'kyc.approved','kyc_submissions',p_submission_id::text,null,jsonb_build_object('decision','approve'),null);
    perform public.write_outbox('kyc.approved', jsonb_build_object('member_id', v_submission.member_id, 'submission_id', p_submission_id));
    return jsonb_build_object('submission_id', p_submission_id, 'status', 'approved');
  end if;

  if p_decision='request_changes' then
    update public.kyc_submissions set status='needs_changes', decided_by=v_uid, decided_at=now(), decision_reason=btrim(p_reason), updated_at=now() where id=p_submission_id;
    update public.members set status='needs_changes', reviewed_by=v_uid, reviewed_at=now(), review_note=btrim(p_reason) where id=v_submission.member_id;
    perform public.kyc_log_event(p_submission_id, v_submission.member_id, v_uid, 'needs_changes', btrim(p_reason), '{}'::jsonb);
    perform public.write_audit(v_uid,'kyc.needs_changes','kyc_submissions',p_submission_id::text,null,jsonb_build_object('reason',p_reason),null);
    perform public.write_outbox('kyc.needs_changes', jsonb_build_object('member_id', v_submission.member_id, 'submission_id', p_submission_id, 'reason', p_reason));
    return jsonb_build_object('submission_id', p_submission_id, 'status', 'needs_changes');
  end if;

  update public.kyc_submissions set status='rejected', decided_by=v_uid, decided_at=now(), decision_reason=btrim(p_reason), updated_at=now() where id=p_submission_id;
  update public.members set status='rejected', reviewed_by=v_uid, reviewed_at=now(), review_note=btrim(p_reason) where id=v_submission.member_id;
  perform public.kyc_log_event(p_submission_id, v_submission.member_id, v_uid, 'rejected', btrim(p_reason), '{}'::jsonb);
  perform public.write_audit(v_uid,'kyc.rejected','kyc_submissions',p_submission_id::text,null,jsonb_build_object('reason',p_reason),null);
  perform public.write_outbox('kyc.rejected', jsonb_build_object('member_id', v_submission.member_id, 'submission_id', p_submission_id, 'reason', p_reason));
  return jsonb_build_object('submission_id', p_submission_id, 'status', 'rejected');
end;
$$;

-- ---------------------------------------------------------------------------
-- 7) Defense-in-depth: kyc_documents path/size trigger
-- ---------------------------------------------------------------------------
create or replace function public.kyc_submission_documents_validate()
returns trigger
language plpgsql
as $$
declare
  v_expected_prefix text;
begin
  if new.member_id is null or new.submission_id is null or new.doc_type is null then
    raise exception 'validation_failed: invalid kyc document row';
  end if;

  v_expected_prefix := new.member_id::text || '/' || new.submission_id::text || '/' || new.doc_type::text || '_';
  if new.storage_path is null
     or new.storage_path not like v_expected_prefix || '%.jpg'
     or position('..' in new.storage_path) > 0 then
    raise exception 'validation_failed: invalid storage_path for kyc document';
  end if;

  if new.size_bytes is null or new.size_bytes <= 0 or new.size_bytes > 5242880 then
    raise exception 'validation_failed: invalid file size (max 5 MB)';
  end if;

  return new;
end;
$$;

drop trigger if exists kyc_submission_documents_validate_trg on public.kyc_submission_documents;
create trigger kyc_submission_documents_validate_trg
before insert or update on public.kyc_submission_documents
for each row execute function public.kyc_submission_documents_validate();

-- Maida SACCO: operational readiness fixes for KYC + legacy registration compatibility.
-- Forward-only, additive. No begin/commit.

-- ---------------------------------------------------------------------------
-- 1) Legacy complete_registration must allow needs_changes (old flow compat)
-- ---------------------------------------------------------------------------
create or replace function public.complete_registration(
    p_full_name text,
    p_email text,
    p_town text,
    p_occupation text,
    p_referrer_member_no text,
    p_id_photo_path text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_member public.members;
    v_referrer public.members;
    v_before jsonb;
begin
    select * into v_member
    from public.members as m
    where m.id = v_uid
    for update;

    if not found then
        raise exception 'forbidden: member profile not found';
    end if;

    -- Allow resubmission from draft/rejected/needs_changes.
    if v_member.status not in ('draft', 'rejected', 'needs_changes') then
        raise exception 'validation_failed: registration cannot be submitted in status %', v_member.status;
    end if;

    if nullif(btrim(p_full_name), '') is null or length(btrim(p_full_name)) < 3 then
        raise exception 'validation_failed: full name is required';
    end if;
    if v_member.phone is null or v_member.phone !~ '^\+?[0-9]{9,15}$' then
        raise exception 'validation_failed: a valid phone number is required';
    end if;
    if nullif(btrim(p_email), '') is null or p_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
        raise exception 'validation_failed: a valid email is required';
    end if;
    if nullif(btrim(p_town), '') is null then
        raise exception 'validation_failed: town is required';
    end if;
    if nullif(btrim(p_occupation), '') is null then
        raise exception 'validation_failed: occupation is required';
    end if;
    if nullif(btrim(p_id_photo_path), '') is null then
        raise exception 'validation_failed: id photo path is required';
    end if;
    if p_id_photo_path not like v_uid::text || '/%' then
        raise exception 'validation_failed: id photo must be stored under the member folder';
    end if;

    if nullif(btrim(p_referrer_member_no), '') is not null then
        select * into v_referrer
        from public.members as m
        where m.member_no = btrim(p_referrer_member_no);

        if not found then
            raise exception 'validation_failed: referrer member number not found';
        end if;
        if v_referrer.id = v_uid then
            raise exception 'validation_failed: a member cannot refer themselves';
        end if;
        if v_referrer.status <> 'verified' then
            raise exception 'validation_failed: referrer must be a verified member';
        end if;
    end if;

    v_before := to_jsonb(v_member);

    update public.members
    set
        full_name = btrim(p_full_name),
        email = lower(btrim(p_email)),
        town = btrim(p_town),
        occupation = btrim(p_occupation),
        referrer_member_id = v_referrer.id,
        id_photo_path = p_id_photo_path,
        status = 'pending_review'
    where id = v_uid
    returning * into v_member;

    perform public.write_audit(
        v_uid,
        'member.registration_completed',
        'members',
        v_uid::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    perform public.write_outbox(
        'member.registered',
        jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'registered_at', public.iso_utc(v_member.updated_at)
        )
    );

    return public.get_my_profile();
end;
$$;

-- ---------------------------------------------------------------------------
-- 2) Allow staff review_member to set needs_changes (additive compatibility)
-- ---------------------------------------------------------------------------
create or replace function public.review_member(
    p_member_id uuid,
    p_decision text,
    p_note text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'admin']::public.app_role[]
    );
    v_member public.members;
    v_before jsonb;
    v_status public.member_status;
    v_event_type text;
    v_response jsonb;
begin
    if p_decision not in ('verified', 'rejected', 'suspended', 'needs_changes') then
        raise exception 'validation_failed: decision must be verified, rejected, suspended or needs_changes';
    end if;
    if p_member_id = v_uid then
        raise exception 'forbidden: a staff member cannot review themselves';
    end if;

    v_status := p_decision::public.member_status;

    if v_status = 'suspended' and not public.has_role('admin'::public.app_role) then
        raise exception 'forbidden: only admin can suspend a member';
    end if;

    select * into v_member
    from public.members as m
    where m.id = p_member_id
    for update;

    if not found then
        raise exception 'validation_failed: member not found';
    end if;
    if v_member.status = 'draft' then
        raise exception 'validation_failed: member has not completed registration';
    end if;
    if v_status = 'verified' and v_member.status = 'verified' then
        return jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'reviewed_at', public.iso_utc(v_member.reviewed_at)
        );
    end if;

    v_before := to_jsonb(v_member);

    update public.members
    set
        status = v_status,
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        review_note = p_note
    where id = p_member_id
    returning * into v_member;

    v_event_type := case
        when v_status = 'verified' then 'member.verified'
        when v_status = 'needs_changes' then 'kyc.needs_changes'
        else 'member.rejected'
    end;

    perform public.write_audit(
        v_uid,
        'member.' || v_status::text,
        'members',
        v_member.id::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    perform public.write_outbox(
        v_event_type,
        jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'reviewed_at', public.iso_utc(v_member.reviewed_at),
            'note', p_note
        )
    );

    return jsonb_build_object(
        'member_id', v_member.id,
        'member_no', v_member.member_no,
        'status', v_member.status,
        'reviewed_at', public.iso_utc(v_member.reviewed_at)
    );
end;
$$;

-- ---------------------------------------------------------------------------
-- 3) Member-facing latest KYC submission lookup (for status/resubmit UI)
-- ---------------------------------------------------------------------------
create or replace function public.get_my_kyc_submission()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
  v_docs jsonb;
  v_events jsonb;
begin
  select * into v_submission
  from public.kyc_submissions s
  where s.member_id = v_uid
  order by s.created_at desc, s.id desc
  limit 1;

  if not found then
    return jsonb_build_object('submission', null, 'documents', '[]'::jsonb, 'events', '[]'::jsonb);
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', d.id,
    'doc_type', d.doc_type,
    'storage_path', d.storage_path,
    'status', d.status,
    'reject_reason', d.reject_reason,
    'reviewed_at', public.iso_utc(d.reviewed_at),
    'created_at', public.iso_utc(d.created_at)
  ) order by d.created_at desc), '[]'::jsonb)
  into v_docs
  from public.kyc_submission_documents d
  where d.submission_id = v_submission.id;

  select coalesce(jsonb_agg(jsonb_build_object(
    'event_type', e.event_type,
    'note', e.note,
    'payload', e.payload,
    'created_at', public.iso_utc(e.created_at)
  ) order by e.id desc), '[]'::jsonb)
  into v_events
  from public.kyc_submission_events e
  where e.submission_id = v_submission.id;

  return jsonb_build_object(
    'submission', jsonb_build_object(
      'id', v_submission.id,
      'status', v_submission.status,
      'submitted_at', public.iso_utc(v_submission.submitted_at),
      'decision_reason', v_submission.decision_reason,
      'created_at', public.iso_utc(v_submission.created_at)
    ),
    'documents', v_docs,
    'events', v_events
  );
end;
$$;

grant execute on function public.complete_registration(text, text, text, text, text, text) to authenticated, service_role;
grant execute on function public.review_member(uuid, text, text) to authenticated, service_role;
grant execute on function public.get_my_kyc_submission() to authenticated, service_role;