-- KYC admin-approval flow: no OTP, per-document review, resubmission and a
-- member-facing status read. Additive/forward-only; no share-state changes.

create or replace function public.submit_registration(
    p_submission_id uuid,
    p_idempotency_key uuid,
    p_consent boolean,
    p_consent_version text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_existing jsonb;
    v_submission public.kyc_submissions;
    v_member public.members;
    v_profile public.members_kyc_profile;
    v_response jsonb;
    v_referrer uuid;
begin
    v_existing := public.idempotency_lookup_for(
        p_idempotency_key, 'submit_registration', v_uid
    );
    if v_existing is not null then return v_existing; end if;
    if public.is_staff() then
        raise exception 'forbidden: staff cannot submit member registration';
    end if;
    if p_consent is distinct from true
        or nullif(btrim(p_consent_version), '') is null then
        raise exception 'validation_failed: privacy consent is required';
    end if;
    if length(p_consent_version) > 64 then
        raise exception 'validation_failed: invalid consent version';
    end if;
    select * into v_submission from public.kyc_submissions
    where id = p_submission_id and member_id = v_uid for update;
    if not found or v_submission.status <> 'draft' then
        raise exception 'conflict: draft submission not found';
    end if;
    select * into v_member from public.members where id = v_uid for update;
    select * into v_profile from public.members_kyc_profile
    where submission_id = p_submission_id;
    if v_profile.submission_id is null
        or v_member.full_name is null or length(btrim(v_member.full_name)) < 3
        or v_member.phone is null
        or v_member.phone !~ '^\+?[0-9]{9,15}$'
        or v_member.email is null
        or v_member.email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'
        or v_member.town is null or v_member.occupation is null
        or v_profile.date_of_birth is null or v_profile.gender is null
        or v_profile.id_type is null or v_profile.id_number is null
        or v_profile.region is null or v_profile.zone is null
        or v_profile.woreda is null then
        raise exception 'validation_failed: required registration fields are missing';
    end if;
    if v_profile.date_of_birth > current_date - interval '18 years' then
        raise exception 'validation_failed: member must be at least 18';
    end if;
    if v_profile.referrer_member_no is not null then
        select id into v_referrer from public.members
        where member_no = v_profile.referrer_member_no and status = 'verified';
        if v_referrer is null or v_referrer = v_uid then
            raise exception 'validation_failed: referrer must be another verified member';
        end if;
    end if;
    if (
        select count(*) from public.kyc_submissions
        where member_id = v_uid
          and status <> 'draft'
          and submitted_at > clock_timestamp() - interval '24 hours'
    ) >= 5 then
        raise exception 'rate_limited: too many registration submissions';
    end if;
    if (
        select count(*) from (
            select distinct on (doc_type) doc_type, status
            from public.kyc_documents
            where submission_id = p_submission_id
            order by doc_type, created_at desc, id desc
        ) as latest
        where latest.status in ('pending', 'approved')
    ) <> 3 then
        raise exception 'validation_failed: front, back and liveness documents are required';
    end if;
    update public.kyc_submissions
    set status = 'submitted', submitted_at = clock_timestamp(),
        consented_at = clock_timestamp(),
        consent_version = btrim(p_consent_version)
    where id = p_submission_id returning * into v_submission;
    update public.members set
        status = 'pending_review',
        referrer_member_id = v_referrer
    where id = v_uid returning * into v_member;
    perform public.write_audit(
        v_uid, 'kyc.submitted', 'kyc_submissions', p_submission_id::text,
        null, to_jsonb(v_submission), p_idempotency_key
    );
    perform public.write_outbox(
        'kyc.submitted',
        jsonb_build_object('submission_id', p_submission_id, 'member_id', v_uid)
    );
    v_response := jsonb_build_object(
        'submission_id', v_submission.id,
        'version', v_submission.version,
        'status', v_submission.status,
        'submitted_at', public.iso_utc(v_submission.submitted_at)
    );
    perform public.idempotency_store(
        p_idempotency_key, 'submit_registration', v_response
    );
    return v_response;
end;
$$;

create or replace function public.register_kyc_document(
    p_submission_id uuid,
    p_doc_type text,
    p_storage_path text,
    p_sha256 text,
    p_size_bytes bigint,
    p_liveness_meta jsonb default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_submission public.kyc_submissions;
    v_doc public.kyc_documents;
    v_mime text;
    v_actual_size bigint;
begin
    if public.is_staff() then
        raise exception 'forbidden: staff cannot register member documents';
    end if;
    select * into v_submission from public.kyc_submissions
    where id = p_submission_id and member_id = v_uid for update;
    if not found or v_submission.status not in ('draft', 'needs_changes') then
        raise exception 'conflict: draft submission not found';
    end if;
    if p_doc_type is null
        or p_doc_type not in ('id_front', 'id_back', 'liveness_selfie') then
        raise exception 'validation_failed: invalid document type';
    end if;
    if p_storage_path !~ (
        '^' || v_uid::text || '/' || p_submission_id::text || '/'
        || p_doc_type
        || '_[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-'
        || '[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}\.jpg$'
    ) then
        raise exception 'validation_failed: invalid document storage path';
    end if;
    if p_sha256 !~ '^[0-9a-fA-F]{64}$'
        or p_size_bytes is null or p_size_bytes not between 1 and 5242880 then
        raise exception 'validation_failed: invalid document metadata';
    end if;
    select o.metadata ->> 'mimetype',
        nullif(o.metadata ->> 'size', '')::bigint
    into v_mime, v_actual_size
    from storage.objects as o
    where o.bucket_id = 'member-ids' and o.name = p_storage_path;
    if not found or v_mime <> 'image/jpeg'
        or v_actual_size is null or v_actual_size > 5242880 then
        raise exception 'validation_failed: uploaded file must be a JPEG under 5 MB';
    end if;
    if v_actual_size <> p_size_bytes then
        raise exception 'validation_failed: uploaded size does not match';
    end if;
    if p_doc_type = 'liveness_selfie'
        and (p_liveness_meta is null or jsonb_typeof(p_liveness_meta) <> 'object') then
        raise exception 'validation_failed: liveness metadata is required';
    end if;
    if v_submission.status = 'needs_changes' and not exists (
        select 1 from (
            select distinct on (doc_type) doc_type, status
            from public.kyc_documents where submission_id = p_submission_id
            order by doc_type, created_at desc, id desc
        ) as latest
        where latest.doc_type = p_doc_type and latest.status = 'rejected'
    ) then
        raise exception 'conflict: only a rejected document can be replaced';
    end if;
    select * into v_doc from public.kyc_documents
    where submission_id = p_submission_id and storage_path = p_storage_path;
    if found then
        if v_doc.member_id <> v_uid or v_doc.submission_id <> p_submission_id then
            raise exception 'forbidden: document path already belongs to another submission';
        end if;
        return jsonb_build_object('document_id', v_doc.id, 'status', v_doc.status);
    end if;
    insert into public.kyc_documents (
        submission_id, member_id, doc_type, storage_path, sha256,
        size_bytes, liveness_meta
    ) values (
        p_submission_id, v_uid, p_doc_type, p_storage_path,
        lower(p_sha256), p_size_bytes, p_liveness_meta
    ) returning * into v_doc;
    return jsonb_build_object('document_id', v_doc.id, 'status', v_doc.status);
end;
$$;

create or replace function public.review_document(
    p_document_id uuid,
    p_decision text,
    p_reason text default null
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
    v_doc public.kyc_documents;
    v_submission public.kyc_submissions;
begin
    if p_decision not in ('approved', 'rejected') then
        raise exception 'validation_failed: decision must be approved or rejected';
    end if;
    if p_decision = 'rejected' and nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: rejection reason is required';
    end if;
    if length(coalesce(p_reason, '')) > 2000 then
        raise exception 'validation_failed: rejection reason is too long';
    end if;
    select * into v_doc from public.kyc_documents
    where id = p_document_id for update;
    if not found then raise exception 'validation_failed: document not found'; end if;
    select * into v_submission from public.kyc_submissions
    where id = v_doc.submission_id for update;
    if v_submission.member_id = v_uid then
        raise exception 'forbidden: staff cannot review their own submission';
    end if;
    if v_submission.status not in ('submitted', 'in_review')
        or v_doc.status <> 'pending' then
        raise exception 'conflict: document is not pending review';
    end if;
    if exists (
        select 1 from public.kyc_documents newer
        where newer.submission_id = v_doc.submission_id
          and newer.doc_type = v_doc.doc_type
          and (newer.created_at, newer.id) > (v_doc.created_at, v_doc.id)
    ) then
        raise exception 'conflict: a newer document must be reviewed';
    end if;
    update public.kyc_documents set status = p_decision,
        reject_reason = case when p_decision = 'rejected' then btrim(p_reason) end,
        reviewed_by = v_uid, reviewed_at = clock_timestamp()
    where id = p_document_id returning * into v_doc;
    update public.kyc_submissions set status = case
        when exists (
            select 1 from (
                select distinct on (doc_type) doc_type, status
                from public.kyc_documents where submission_id = v_submission.id
                order by doc_type, created_at desc, id desc
            ) as latest where latest.status = 'pending'
        ) then 'in_review'
        when exists (
            select 1 from (
                select distinct on (doc_type) doc_type, status
                from public.kyc_documents where submission_id = v_submission.id
                order by doc_type, created_at desc, id desc
            ) as latest where latest.status = 'rejected'
        ) then 'needs_changes'
        else 'in_review' end
    where id = v_submission.id;
    perform public.write_audit(
        v_uid, 'kyc.document_' || p_decision, 'kyc_documents',
        v_doc.id::text, null, to_jsonb(v_doc), null
    );
    perform public.write_outbox(
        'kyc.document_' || p_decision,
        jsonb_build_object(
            'submission_id', v_submission.id, 'member_id', v_doc.member_id
        )
    );
    return jsonb_build_object(
        'document_id', v_doc.id,
        'status', v_doc.status,
        'reject_reason', v_doc.reject_reason
    );
end;
$$;

create or replace function public.resubmit_registration(
    p_submission_id uuid,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_existing jsonb;
    v_sub public.kyc_submissions;
    v_resp jsonb;
begin
    v_existing := public.idempotency_lookup_for(
        p_idempotency_key, 'resubmit_registration', v_uid
    );
    if v_existing is not null then return v_existing; end if;
    select * into v_sub from public.kyc_submissions
    where id = p_submission_id and member_id = v_uid for update;
    if not found or v_sub.status <> 'needs_changes' then
        raise exception 'conflict: no submission is waiting for corrections';
    end if;
    if (select count(*) from (
            select distinct on (doc_type) doc_type, status
            from public.kyc_documents where submission_id = p_submission_id
            order by doc_type, created_at desc, id desc
        ) as latest where latest.status in ('pending', 'approved')) <> 3 then
        raise exception 'validation_failed: replace every rejected document first';
    end if;
    update public.kyc_submissions
    set status = 'submitted', submitted_at = clock_timestamp(),
        decision_reason = null
    where id = p_submission_id returning * into v_sub;
    perform public.write_audit(
        v_uid, 'kyc.resubmitted', 'kyc_submissions',
        p_submission_id::text, null, to_jsonb(v_sub), p_idempotency_key
    );
    perform public.write_outbox(
        'kyc.resubmitted',
        jsonb_build_object('submission_id', p_submission_id, 'member_id', v_uid)
    );
    v_resp := jsonb_build_object(
        'submission_id', v_sub.id, 'status', v_sub.status
    );
    perform public.idempotency_store(
        p_idempotency_key, 'resubmit_registration', v_resp
    );
    return v_resp;
end;
$$;

create or replace function public.get_my_kyc_status()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_sub public.kyc_submissions;
    v_member_status public.member_status;
begin
    select status into v_member_status from public.members where id = v_uid;
    select * into v_sub from public.kyc_submissions
    where member_id = v_uid order by version desc limit 1;
    if not found then
        return jsonb_build_object(
            'member_status', v_member_status,
            'submission', null,
            'documents', '[]'::jsonb
        );
    end if;
    return jsonb_build_object(
        'member_status', v_member_status,
        'submission', jsonb_build_object(
            'id', v_sub.id,
            'status', v_sub.status,
            'submitted_at', public.iso_utc(v_sub.submitted_at),
            'decided_at', public.iso_utc(v_sub.decided_at),
            'decision_reason', v_sub.decision_reason
        ),
        'documents', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', l.id,
                'doc_type', l.doc_type,
                'status', l.status,
                'reject_reason', l.reject_reason,
                'reviewed_at', public.iso_utc(l.reviewed_at)
            ) order by l.doc_type)
            from (
                select distinct on (doc_type) *
                from public.kyc_documents
                where submission_id = v_sub.id
                order by doc_type, created_at desc, id desc
            ) as l
        ), '[]'::jsonb)
    );
end;
$$;

create or replace function public.get_kyc_submission_detail(p_submission_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_sub public.kyc_submissions;
begin
    perform public.require_staff(
        array['secretary', 'admin']::public.app_role[]
    );
    select * into v_sub from public.kyc_submissions
    where id = p_submission_id;
    if not found then
        raise exception 'validation_failed: submission not found';
    end if;
    return jsonb_build_object(
        'submission', jsonb_build_object(
            'id', v_sub.id,
            'member_id', v_sub.member_id,
            'status', v_sub.status,
            'version', v_sub.version,
            'submitted_at', public.iso_utc(v_sub.submitted_at),
            'decision_reason', v_sub.decision_reason
        ),
        'member', (
            select jsonb_build_object(
                'member_no', m.member_no,
                'full_name', m.full_name,
                'phone', m.phone,
                'email', m.email,
                'town', m.town,
                'occupation', m.occupation
            ) from public.members as m where m.id = v_sub.member_id
        ),
        'profile', (
            select to_jsonb(p) - 'submission_id' - 'member_id'
            from public.members_kyc_profile as p
            where p.submission_id = v_sub.id
        ),
        'documents', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', l.id,
                'doc_type', l.doc_type,
                'status', l.status,
                'storage_path', l.storage_path,
                'reject_reason', l.reject_reason,
                'liveness_meta', l.liveness_meta,
                'created_at', public.iso_utc(l.created_at)
            ) order by l.doc_type)
            from (
                select distinct on (doc_type) *
                from public.kyc_documents
                where submission_id = v_sub.id
                order by doc_type, created_at desc, id desc
            ) as l
        ), '[]'::jsonb)
    );
end;
$$;

revoke all on function public.resubmit_registration(uuid, uuid) from public, anon;

revoke all on function public.get_my_kyc_status() from public, anon;

revoke all on function public.get_kyc_submission_detail(uuid)
    from public, anon;

grant execute on function public.resubmit_registration(uuid, uuid)
    to authenticated;

grant execute on function public.get_my_kyc_status() to authenticated;

grant execute on function public.get_kyc_submission_detail(uuid)
    to authenticated;
