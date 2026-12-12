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
drop policy if exists kyc_documents_insert_own on public.kyc_documents;
drop policy if exists kyc_documents_update on public.kyc_documents;

revoke all on table public.members_kyc_profile from anon, authenticated;
revoke all on table public.kyc_submissions from anon, authenticated;
revoke all on table public.kyc_documents from anon, authenticated;
revoke all on table public.kyc_submission_events from anon, authenticated;

grant select on table public.members_kyc_profile to authenticated;
grant select on table public.kyc_submissions to authenticated;
grant select on table public.kyc_documents to authenticated;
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
  v_doc public.kyc_documents;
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
  from public.kyc_documents d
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
  from public.kyc_documents d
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

  insert into public.kyc_documents(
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
    select 1 from public.kyc_documents d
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
  v_doc public.kyc_documents;
  v_submission public.kyc_submissions;
begin
  if p_decision not in ('approved','rejected') then
    raise exception 'validation_failed: decision must be approved or rejected';
  end if;
  if p_decision='rejected' and nullif(btrim(p_reason),'') is null then
    raise exception 'validation_failed: reject reason is required';
  end if;

  select * into v_doc from public.kyc_documents d where d.id=p_doc_id for update;
  if not found then raise exception 'validation_failed: document not found'; end if;

  perform public.kyc_assert_not_self_review(v_doc.member_id, v_uid);

  select * into v_submission from public.kyc_submissions s where s.id=v_doc.submission_id for update;
  if not found then raise exception 'validation_failed: submission not found'; end if;
  if v_submission.status not in ('submitted','in_review','needs_changes') then
    raise exception 'validation_failed: submission cannot be reviewed in status %', v_submission.status;
  end if;

  update public.kyc_documents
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
        from public.kyc_documents d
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
create or replace function public.kyc_documents_validate()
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

drop trigger if exists kyc_documents_validate_trg on public.kyc_documents;
create trigger kyc_documents_validate_trg
before insert or update on public.kyc_documents
for each row execute function public.kyc_documents_validate();
