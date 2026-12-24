-- Maida operation roles/authorization deploy part 21
-- Source: supabase/migrations/20261223090400_demo_seed_helpers.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Service-role demo seeding helpers. The accounts are created with the Auth
-- admin API by scripts/seed-demo-accounts.mjs, then these RPCs make one
-- member verified with holdings/course/notification, make one reviewer, and
-- create one realistic pending registration with placeholder JPEG documents.
-- Credentials never enter the database or this file.
-- Service-role demo seeding inserts submissions directly. Keep the member-only
-- resubmission guard for every app role while allowing this service-only path.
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
    if current_setting('role', true) = 'service_role' then
        return new;
    end if;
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

-- Service-role provisioning/seeding may verify members directly. Application
-- roles still need an approved KYC submission.
create or replace function public.guard_member_kyc_approval()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    if current_setting('role', true) = 'service_role' then
        return new;
    end if;
    if new.status = 'verified' and old.status <> 'verified'
        and auth.uid() is not null
        and coalesce((
            select s.status = 'approved'
            from public.kyc_submissions s
            where s.member_id = new.id
            order by s.version desc
            limit 1
        ), false) is not true then
        raise exception 'forbidden: KYC approval is required before verification';
    end if;
    return new;
end;
$$;

revoke all on function public.guard_member_kyc_approval()
    from public, anon, authenticated;

commit;
