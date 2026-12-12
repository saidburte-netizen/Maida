-- Maida SACCO: KYC RPCs.
-- Forward-only and additive. SECURITY DEFINER + fixed search_path.

begin;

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
  v_doc public.kyc_documents;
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
  insert into public.kyc_documents(submission_id, member_id, doc_type, storage_path, sha256, size_bytes, status, liveness_meta)
  values (p_submission_id, v_uid, p_doc_type, p_storage_path, nullif(btrim(p_sha256),''), p_size_bytes, 'pending', coalesce(p_liveness_meta,'{}'::jsonb))
  returning * into v_doc;

  perform public.kyc_log_event(p_submission_id, v_uid, v_uid, 'document_registered', p_doc_type::text,
    jsonb_build_object('document_id', v_doc.id, 'doc_type', p_doc_type, 'sha256', v_doc.sha256));
  return jsonb_build_object('document_id', v_doc.id, 'status', v_doc.status, 'doc_type', v_doc.doc_type);
end;
$$;
