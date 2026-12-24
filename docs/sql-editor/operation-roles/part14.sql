-- Maida operation roles/authorization deploy part 14
-- Source: supabase/migrations/20261223090300_role_permission_matrix.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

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
        array['secretary', 'admin', 'registration_reviewer']::public.app_role[]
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
            ) as latest where latest.status = 'rejected'
        ) then 'needs_changes'
        when exists (
            select 1 from (
                select distinct on (doc_type) doc_type, status
                from public.kyc_documents where submission_id = v_submission.id
                order by doc_type, created_at desc, id desc
            ) as latest where latest.status = 'pending'
        ) then 'in_review'
        else 'in_review' end,
        decision_reason = case when p_decision = 'rejected'
            then btrim(p_reason) else decision_reason end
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

commit;
