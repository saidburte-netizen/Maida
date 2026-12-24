-- Maida operation roles/authorization deploy part 15
-- Source: supabase/migrations/20261223090300_role_permission_matrix.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.decide_registration(
    p_submission_id uuid,
    p_decision text,
    p_reason text default null,
    p_document_ids uuid[] default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin', 'registration_reviewer']::public.app_role[]);
    v_submission public.kyc_submissions;
    v_document_id uuid;
begin
    if p_decision not in ('approve', 'reject', 'request_changes') then
        raise exception 'validation_failed: invalid registration decision';
    end if;
    if p_decision <> 'approve' and nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: decision reason is required';
    end if;
    if length(coalesce(p_reason, '')) > 2000
        or coalesce(cardinality(p_document_ids), 0) > 3 then
        raise exception 'validation_failed: decision payload is too large';
    end if;
    select * into v_submission from public.kyc_submissions
    where id = p_submission_id for update;
    if not found then raise exception 'validation_failed: submission not found'; end if;
    if v_submission.member_id = v_uid then
        raise exception 'forbidden: staff cannot review their own submission';
    end if;
    if v_submission.status not in ('submitted', 'in_review', 'needs_changes') then
        raise exception 'conflict: submission is not awaiting a decision';
    end if;
    if p_decision = 'approve' and (
        (select count(*) from (
            select distinct doc_type from public.kyc_documents
            where submission_id = p_submission_id
        ) as types) <> 3
        or exists (select 1 from (
            select distinct on (doc_type) doc_type, status
            from public.kyc_documents where submission_id = p_submission_id
            order by doc_type, created_at desc, id desc
        ) as latest where latest.status <> 'approved'
        )
    ) then
        raise exception 'conflict: every latest document must be approved';
    end if;
    if p_decision = 'request_changes' then
        if coalesce(cardinality(p_document_ids), 0) = 0 then
            raise exception 'validation_failed: select documents that need changes';
        end if;
        foreach v_document_id in array p_document_ids loop
            update public.kyc_documents set status = 'rejected',
                reject_reason = btrim(p_reason), reviewed_by = v_uid,
                reviewed_at = clock_timestamp()
            where id = v_document_id and submission_id = p_submission_id
                and status = 'pending';
            if not found then
                raise exception 'validation_failed: selected document is not pending in this submission';
            end if;
        end loop;
    end if;
    update public.kyc_submissions set
        status = case p_decision
            when 'approve' then 'approved'
            when 'reject' then 'rejected'
            else 'needs_changes'
        end,
        decided_by = v_uid,
        decided_at = clock_timestamp(),
        decision_reason = nullif(btrim(p_reason), '')
    where id = p_submission_id returning * into v_submission;
    if p_decision in ('approve', 'reject') then
        update public.members set status = case
            when p_decision = 'approve' then 'verified'::public.member_status
            else 'rejected'::public.member_status
        end, reviewed_by = v_uid, reviewed_at = clock_timestamp(),
        review_note = nullif(btrim(p_reason), '')
        where id = v_submission.member_id;
    end if;
    perform public.write_audit(
        v_uid, 'kyc.registration_' || p_decision,
        'kyc_submissions', p_submission_id::text,
        null, to_jsonb(v_submission), null
    );
    perform public.write_outbox(
        'kyc.registration_' || p_decision,
        jsonb_build_object(
            'submission_id', p_submission_id, 'member_id', v_submission.member_id,
            'status', v_submission.status, 'reason', nullif(btrim(p_reason), '')
        )
    );
    return jsonb_build_object(
        'submission_id', v_submission.id, 'status', v_submission.status,
        'decided_at', public.iso_utc(v_submission.decided_at)
    );
end;
$$;

commit;
