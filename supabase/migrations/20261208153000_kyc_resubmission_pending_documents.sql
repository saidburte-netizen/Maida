-- Preserve documents already awaiting review when a member resubmits changes.
-- Rejected documents are deliberately not copied; approved documents are
-- copied by save_registration_draft.

begin;

create or replace function public.carry_pending_kyc_documents()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := auth.uid();
    v_previous uuid;
begin
    if v_uid is null or new.member_id <> v_uid or public.is_staff() then
        raise exception 'forbidden: only the member can create a resubmission';
    end if;

    select id into v_previous
    from public.kyc_submissions
    where member_id = new.member_id
      and version = new.version - 1
      and status = 'needs_changes';

    if v_previous is not null then
        insert into public.kyc_documents (
            submission_id, member_id, doc_type, storage_path, sha256,
            size_bytes, status, liveness_meta
        )
        select new.id, member_id, doc_type, storage_path, sha256,
            size_bytes, 'pending', liveness_meta
        from public.kyc_documents
        where submission_id = v_previous and status = 'pending'
        on conflict (submission_id, storage_path) do nothing;
    end if;

    return new;
end;
$$;

revoke all on function public.carry_pending_kyc_documents()
    from public, anon, authenticated;

drop trigger if exists kyc_carry_pending_documents
    on public.kyc_submissions;
create trigger kyc_carry_pending_documents
after insert on public.kyc_submissions
for each row execute function public.carry_pending_kyc_documents();

commit;
