-- Maida SACCO · Part 3 of 10: KYC documents table and private storage bucket. Needs: core migrations.
-- Safe to re-run.
begin;

create table if not exists public.kyc_documents (
    id uuid primary key default gen_random_uuid(),
    member_id uuid not null references public.members (id) on delete cascade,
    doc_type text not null check (doc_type in (
        'national_id', 'kebele_id', 'passport', 'driving_license',
        'selfie', 'proof_of_address', 'other')),
    storage_path text not null,
    status text not null default 'pending'
        check (status in ('pending', 'approved', 'rejected', 'superseded')),
    rejection_reason text,
    reviewed_by uuid references auth.users (id),
    reviewed_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint kyc_path_owner
        check (split_part(storage_path, '/', 1) = member_id::text),
    constraint kyc_reject_needs_reason
        check (status <> 'rejected' or length(trim(coalesce(rejection_reason, ''))) > 0),
    constraint kyc_reviewer_not_owner
        check (reviewed_by is null or reviewed_by <> member_id)
);
create index if not exists kyc_member_idx
    on public.kyc_documents (member_id, doc_type, created_at desc);
create index if not exists kyc_queue_idx
    on public.kyc_documents (status, created_at);
create unique index if not exists kyc_one_live_per_type
    on public.kyc_documents (member_id, doc_type)
    where status in ('pending', 'approved');

drop trigger if exists kyc_documents_set_updated_at on public.kyc_documents;
create trigger kyc_documents_set_updated_at
before update on public.kyc_documents
for each row execute function public.set_updated_at();

-- Private bucket; files live under <member uuid>/<file>.
do $$
begin
    if to_regclass('storage.buckets') is not null then
        insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
        values ('kyc-documents', 'kyc-documents', false, 5242880,
                array['image/jpeg', 'image/png', 'application/pdf'])
        on conflict (id) do update
        set public = false,
            file_size_limit = excluded.file_size_limit,
            allowed_mime_types = excluded.allowed_mime_types;
    end if;

    if to_regclass('storage.objects') is not null then
        execute 'drop policy if exists kyc_insert_own on storage.objects';
        execute $p$
            create policy kyc_insert_own on storage.objects
            for insert to authenticated
            with check (bucket_id = 'kyc-documents'
                and (storage.foldername(name))[1] = auth.uid()::text)
        $p$;
        execute 'drop policy if exists kyc_select_own on storage.objects';
        execute $p$
            create policy kyc_select_own on storage.objects
            for select to authenticated
            using (bucket_id = 'kyc-documents'
                and (storage.foldername(name))[1] = auth.uid()::text)
        $p$;
        execute 'drop policy if exists kyc_staff_select on storage.objects';
        execute $p$
            create policy kyc_staff_select on storage.objects
            for select to authenticated
            using (bucket_id = 'kyc-documents'
                and public.has_any_role(array['secretary', 'admin']::public.app_role[]))
        $p$;
    end if;
end
$$;

alter table public.kyc_documents enable row level security;
revoke all on public.kyc_documents from anon, authenticated;

commit;
