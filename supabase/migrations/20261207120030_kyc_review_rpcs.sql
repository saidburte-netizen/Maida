-- Maida SACCO: KYC submission/review RPCs (Phase 2).
begin;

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
      select 1 from public.kyc_documents d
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
      (select count(*) from public.kyc_documents d where d.submission_id=s.id and d.status='pending') as pending_docs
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
  from public.kyc_documents d where d.submission_id=p_submission_id;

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

commit;
