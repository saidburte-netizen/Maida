-- Maida operation roles/authorization deploy part 26
-- Source: supabase/migrations/20261223090500_resubmission_version_tracking.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Resubmitting after corrections advances the submission version so the
-- reviewer queue and detail screens can identify a resubmission, and clears
-- the previous decision metadata. The replacement documents themselves are
-- written by register_kyc_document before this call.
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
    v_next_version integer;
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
    if exists (
        select 1 from public.kyc_submissions
        where member_id = v_uid and version > v_sub.version
    ) then
        raise exception 'conflict: this submission has been superseded';
    end if;
    if (select count(*) from (
            select distinct on (doc_type) doc_type, status
            from public.kyc_documents where submission_id = p_submission_id
            order by doc_type, created_at desc, id desc
        ) as latest where latest.status in ('pending', 'approved')) <> 3 then
        raise exception 'validation_failed: replace every rejected document first';
    end if;
    v_next_version := v_sub.version + 1;
    update public.kyc_submissions
    set status = 'submitted', version = v_next_version,
        submitted_at = clock_timestamp(), decision_reason = null,
        decided_by = null, decided_at = null
    where id = p_submission_id returning * into v_sub;
    perform public.write_audit(
        v_uid, 'kyc.resubmitted', 'kyc_submissions',
        p_submission_id::text, null, to_jsonb(v_sub), p_idempotency_key
    );
    perform public.write_outbox(
        'kyc.resubmitted',
        jsonb_build_object('submission_id', p_submission_id,
            'member_id', v_uid, 'version', v_sub.version)
    );
    v_resp := jsonb_build_object(
        'submission_id', v_sub.id, 'status', v_sub.status,
        'version', v_sub.version
    );
    perform public.idempotency_store(
        p_idempotency_key, 'resubmit_registration', v_resp
    );
    return v_resp;
end;
$$;

revoke all on function public.resubmit_registration(uuid, uuid)
    from public, anon;

grant execute on function public.resubmit_registration(uuid, uuid)
    to authenticated, service_role;

commit;
