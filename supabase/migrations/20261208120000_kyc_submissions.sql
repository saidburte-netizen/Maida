-- Versioned KYC submissions. Sensitive documents are served only by the
-- authenticated Edge Function, which signs each object for 60 seconds.

begin;

create table if not exists public.kyc_id_types (
    code text primary key,
    active boolean not null default true,
    created_at timestamptz not null default now(),
    constraint kyc_id_types_code_format check (code ~ '^[a-z][a-z0-9_]{1,39}$')
);

insert into public.kyc_id_types (code)
values ('fayida'), ('kebele'), ('passport'), ('drivers_license')
on conflict (code) do nothing;

create table if not exists public.kyc_submissions (
    id uuid primary key default gen_random_uuid(),
    member_id uuid not null references public.members (id) on delete cascade,
    version integer not null check (version > 0),
    status text not null default 'draft'
        check (status in (
            'draft', 'submitted', 'in_review', 'needs_changes',
            'approved', 'rejected', 'withdrawn'
        )),
    submitted_at timestamptz,
    consented_at timestamptz,
    consent_version text,
    decided_by uuid references auth.users (id),
    decided_at timestamptz,
    decision_reason text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (member_id, version)
);

create unique index if not exists kyc_one_draft_per_member
    on public.kyc_submissions (member_id) where status = 'draft';
create index if not exists kyc_review_queue_idx
    on public.kyc_submissions (status, submitted_at desc);

create table if not exists public.members_kyc_profile (
    submission_id uuid primary key
        references public.kyc_submissions (id) on delete cascade,
    member_id uuid not null references public.members (id) on delete cascade,
    date_of_birth date,
    gender text,
    id_type text references public.kyc_id_types (code),
    id_number text,
    region text,
    zone text,
    woreda text,
    kebele text,
    referrer_member_no text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint members_kyc_profile_gender_check check (
        gender is null or gender in ('female', 'male', 'other', 'prefer_not_to_say')
    )
);
create index if not exists members_kyc_profile_member_idx
    on public.members_kyc_profile (member_id, created_at desc);

create table if not exists public.kyc_documents (
    id uuid primary key default gen_random_uuid(),
    submission_id uuid not null
        references public.kyc_submissions (id) on delete cascade,
    member_id uuid not null references public.members (id) on delete cascade,
    doc_type text not null
        check (doc_type in ('id_front', 'id_back', 'liveness_selfie')),
    storage_path text not null,
    sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
    size_bytes bigint not null check (size_bytes between 1 and 5242880),
    status text not null default 'pending'
        check (status in ('pending', 'approved', 'rejected')),
    reject_reason text,
    reviewed_by uuid references auth.users (id),
    reviewed_at timestamptz,
    liveness_meta jsonb,
    created_at timestamptz not null default now(),
    constraint kyc_document_liveness_meta_check check (
        liveness_meta is null or (
            doc_type = 'liveness_selfie'
            and jsonb_typeof(liveness_meta) = 'object'
            and pg_column_size(liveness_meta) <= 16384
        )
    ),
    constraint kyc_document_review_check check (
        (status = 'pending' and reviewed_by is null and reviewed_at is null)
        or (status <> 'pending' and reviewed_by is not null and reviewed_at is not null)
    )
);
create index if not exists kyc_documents_submission_idx
    on public.kyc_documents (submission_id, doc_type, created_at desc);
create unique index if not exists kyc_documents_submission_path_unique
    on public.kyc_documents (submission_id, storage_path);
create index if not exists kyc_documents_member_idx
    on public.kyc_documents (member_id, created_at desc);

drop trigger if exists kyc_submissions_set_updated_at on public.kyc_submissions;
create trigger kyc_submissions_set_updated_at
before update on public.kyc_submissions
for each row execute function public.set_updated_at();

drop trigger if exists members_kyc_profile_set_updated_at on public.members_kyc_profile;
create trigger members_kyc_profile_set_updated_at
before update on public.members_kyc_profile
for each row execute function public.set_updated_at();

alter table public.kyc_id_types enable row level security;
alter table public.kyc_submissions enable row level security;
alter table public.members_kyc_profile enable row level security;
alter table public.kyc_documents enable row level security;

drop policy if exists kyc_id_types_read_active on public.kyc_id_types;
create policy kyc_id_types_read_active on public.kyc_id_types
for select to authenticated using (active);

drop policy if exists kyc_submissions_read_own on public.kyc_submissions;
create policy kyc_submissions_read_own on public.kyc_submissions
for select to authenticated using (member_id = auth.uid());

drop policy if exists members_kyc_profile_read_own on public.members_kyc_profile;
create policy members_kyc_profile_read_own on public.members_kyc_profile
for select to authenticated using (member_id = auth.uid());

drop policy if exists kyc_documents_read_own on public.kyc_documents;
create policy kyc_documents_read_own on public.kyc_documents
for select to authenticated using (member_id = auth.uid());

revoke all on public.kyc_id_types, public.kyc_submissions,
    public.members_kyc_profile, public.kyc_documents from anon, authenticated;
grant select on public.kyc_id_types, public.kyc_submissions,
    public.members_kyc_profile, public.kyc_documents to authenticated;
grant all on public.kyc_id_types, public.kyc_submissions,
    public.members_kyc_profile, public.kyc_documents to service_role;

-- Reviewers get cross-member document access only through the audited Edge
-- Function; direct storage access would bypass its short-lived URLs.
do $$
begin
    if to_regclass('storage.objects') is not null then
        execute 'drop policy if exists member_ids_direct_access_limiter on storage.objects';
        execute $policy$
            create policy member_ids_direct_access_limiter on storage.objects
            as restrictive for select to authenticated
            using (
                bucket_id <> 'member-ids'
                or (storage.foldername(name))[1] = auth.uid()::text
            )
        $policy$;
    end if;
end
$$;

create or replace function public.save_registration_draft(
    p_full_name text,
    p_email text,
    p_town text,
    p_occupation text,
    p_date_of_birth date,
    p_gender text,
    p_id_type text,
    p_id_number text,
    p_region text,
    p_zone text,
    p_woreda text,
    p_kebele text,
    p_referrer_member_no text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_member public.members;
    v_submission public.kyc_submissions;
    v_latest public.kyc_submissions;
begin
    if public.is_staff() then
        raise exception 'forbidden: staff cannot submit member registration';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(v_uid::text, 0));
    select * into v_member from public.members where id = v_uid for update;
    if not found then
        raise exception 'forbidden: member profile not found';
    end if;
    if v_member.status not in ('draft', 'rejected', 'pending_review') then
        raise exception 'conflict: registration is not editable in this status';
    end if;
    if length(coalesce(p_full_name, '')) > 200
        or length(coalesce(p_email, '')) > 254
        or length(coalesce(p_town, '')) > 120
        or length(coalesce(p_occupation, '')) > 120
        or length(coalesce(p_id_number, '')) > 100
        or length(coalesce(p_region, '')) > 100
        or length(coalesce(p_zone, '')) > 100
        or length(coalesce(p_woreda, '')) > 100
        or length(coalesce(p_kebele, '')) > 100
        or length(coalesce(p_referrer_member_no, '')) > 32 then
        raise exception 'validation_failed: registration field is too long';
    end if;
    if p_date_of_birth > current_date - interval '18 years' then
        raise exception 'validation_failed: member must be at least 18';
    end if;
    if p_gender is not null and p_gender not in (
        'female', 'male', 'other', 'prefer_not_to_say'
    ) then
        raise exception 'validation_failed: invalid gender';
    end if;
    if p_id_type is not null and not exists (
        select 1 from public.kyc_id_types where code = p_id_type and active
    ) then
        raise exception 'validation_failed: unsupported ID type';
    end if;

    select * into v_submission
    from public.kyc_submissions
    where member_id = v_uid and status = 'draft'
    for update;

    if not found then
        select * into v_latest from public.kyc_submissions
        where member_id = v_uid order by version desc limit 1;
        if found and v_latest.status not in ('needs_changes', 'rejected', 'withdrawn') then
            raise exception 'conflict: an active registration already exists';
        end if;
        insert into public.kyc_submissions (member_id, version)
        values (v_uid, coalesce(v_latest.version, 0) + 1)
        returning * into v_submission;
        if found and v_latest.id is not null then
            insert into public.members_kyc_profile (
                submission_id, member_id, date_of_birth, gender, id_type,
                id_number, region, zone, woreda, kebele, referrer_member_no
            )
            select v_submission.id, member_id, date_of_birth, gender, id_type,
                id_number, region, zone, woreda, kebele, referrer_member_no
            from public.members_kyc_profile
            where submission_id = v_latest.id;
            insert into public.kyc_documents (
                submission_id, member_id, doc_type, storage_path, sha256,
                size_bytes, status, reviewed_by, reviewed_at, liveness_meta
            )
            select v_submission.id, member_id, doc_type, storage_path, sha256,
                size_bytes, status, reviewed_by, reviewed_at, liveness_meta
            from public.kyc_documents
            where submission_id = v_latest.id and status = 'approved';
        end if;
    end if;

    update public.members
    set full_name = coalesce(nullif(btrim(p_full_name), ''), full_name),
        email = coalesce(lower(nullif(btrim(p_email), '')), email),
        town = coalesce(nullif(btrim(p_town), ''), town),
        occupation = coalesce(nullif(btrim(p_occupation), ''), occupation)
    where id = v_uid;

    insert into public.members_kyc_profile (
        submission_id, member_id, date_of_birth, gender, id_type, id_number,
        region, zone, woreda, kebele, referrer_member_no
    )
    values (
        v_submission.id, v_uid, p_date_of_birth, p_gender, p_id_type,
        nullif(btrim(p_id_number), ''), nullif(btrim(p_region), ''),
        nullif(btrim(p_zone), ''), nullif(btrim(p_woreda), ''),
        nullif(btrim(p_kebele), ''), nullif(btrim(p_referrer_member_no), '')
    )
    on conflict (submission_id) do update set
        date_of_birth = coalesce(excluded.date_of_birth, members_kyc_profile.date_of_birth),
        gender = coalesce(excluded.gender, members_kyc_profile.gender),
        id_type = coalesce(excluded.id_type, members_kyc_profile.id_type),
        id_number = coalesce(excluded.id_number, members_kyc_profile.id_number),
        region = coalesce(excluded.region, members_kyc_profile.region),
        zone = coalesce(excluded.zone, members_kyc_profile.zone),
        woreda = coalesce(excluded.woreda, members_kyc_profile.woreda),
        kebele = coalesce(excluded.kebele, members_kyc_profile.kebele),
        referrer_member_no = coalesce(
            excluded.referrer_member_no, members_kyc_profile.referrer_member_no
        );

    return jsonb_build_object(
        'submission_id', v_submission.id,
        'version', v_submission.version,
        'status', v_submission.status
    );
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
    if not found or v_submission.status <> 'draft' then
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
    )
    values (
        p_submission_id, v_uid, p_doc_type, p_storage_path,
        lower(p_sha256), p_size_bytes, p_liveness_meta
    )
    returning * into v_doc;
    return jsonb_build_object('document_id', v_doc.id, 'status', v_doc.status);
end;
$$;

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
        or v_member.email is null or v_member.email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'
        or v_member.town is null or v_member.occupation is null
        or v_profile.date_of_birth is null or v_profile.gender is null
        or v_profile.id_type is null or v_profile.id_number is null
        or v_profile.region is null or v_profile.zone is null or v_profile.woreda is null then
        raise exception 'validation_failed: required registration fields are missing';
    end if;
    if v_profile.date_of_birth > current_date - interval '18 years' then
        raise exception 'validation_failed: member must be at least 18';
    end if;
    if not exists (
        select 1 from auth.users u
        where u.id = v_uid and u.phone_confirmed_at is not null
    ) then
        raise exception 'validation_failed: verified phone number is required';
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
        consented_at = clock_timestamp(), consent_version = btrim(p_consent_version)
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
        'submission_id', v_submission.id, 'version', v_submission.version,
        'status', v_submission.status, 'submitted_at', public.iso_utc(v_submission.submitted_at)
    );
    perform public.idempotency_store(
        p_idempotency_key, 'submit_registration', v_response
    );
    return v_response;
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
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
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
    if v_submission.status not in ('submitted', 'in_review') or v_doc.status <> 'pending' then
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
        when p_decision = 'rejected' then 'needs_changes' else 'in_review' end
    where id = v_submission.id;
    perform public.write_audit(
        v_uid, 'kyc.document_' || p_decision, 'kyc_documents',
        v_doc.id::text, null, to_jsonb(v_doc), null
    );
    perform public.write_outbox(
        'kyc.document_' || p_decision,
        jsonb_build_object('submission_id', v_submission.id, 'member_id', v_doc.member_id)
    );
    return jsonb_build_object(
        'document_id', v_doc.id, 'status', v_doc.status,
        'reject_reason', v_doc.reject_reason
    );
end;
$$;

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
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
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

create or replace function public.get_review_queue(
    p_filter text default 'registrations',
    p_page integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_result jsonb;
begin
    perform public.require_staff(array['secretary', 'admin']::public.app_role[]);
    if p_filter is null or p_filter not in ('registrations', 'documents', 'all') then
        raise exception 'validation_failed: unsupported queue filter';
    end if;
    if coalesce(p_page, 0) > 1000 then
        raise exception 'validation_failed: page is too large';
    end if;
    select jsonb_build_object(
        'items', coalesce(jsonb_agg(to_jsonb(q) order by q.submitted_at desc), '[]'::jsonb),
        'page', greatest(coalesce(p_page, 0), 0)
    ) into v_result
    from (
        select s.id, s.member_id, m.member_no, m.full_name, s.version,
            s.status, s.submitted_at,
            greatest(0, floor(extract(epoch from (clock_timestamp() - s.submitted_at)) / 3600))::integer as age_hours
        from public.kyc_submissions s
        join public.members m on m.id = s.member_id
        where s.status in ('submitted', 'in_review', 'needs_changes')
          and (
              p_filter <> 'documents'
              or exists (
                  select 1 from public.kyc_documents d
                  where d.submission_id = s.id and d.status = 'pending'
              )
          )
        order by s.submitted_at desc
        limit 25 offset greatest(coalesce(p_page, 0), 0) * 25
    ) q;
    return v_result;
end;
$$;

create or replace function public.get_submission_detail(p_submission_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
    v_submission public.kyc_submissions;
    v_member public.members;
    v_profile public.members_kyc_profile;
    v_result jsonb;
begin
    select * into v_submission from public.kyc_submissions
    where id = p_submission_id;
    if not found then raise exception 'validation_failed: submission not found'; end if;
    if v_submission.member_id = v_uid then
        raise exception 'forbidden: staff cannot review their own submission';
    end if;
    select * into v_member from public.members where id = v_submission.member_id;
    select * into v_profile from public.members_kyc_profile
    where submission_id = p_submission_id;
    select jsonb_build_object(
        'submission', to_jsonb(v_submission),
        'member', jsonb_build_object(
            'member_no', v_member.member_no, 'full_name', v_member.full_name,
            'phone', v_member.phone, 'email', v_member.email, 'town', v_member.town,
            'occupation', v_member.occupation
        ),
        'profile', to_jsonb(v_profile),
        'documents', coalesce(jsonb_agg(to_jsonb(d) order by d.created_at), '[]'::jsonb)
    ) into v_result
    from public.kyc_documents d
    where d.submission_id = p_submission_id;
    perform public.write_audit(
        v_uid, 'kyc.submission_viewed', 'kyc_submissions',
        p_submission_id::text, null,
        jsonb_build_object('document_count', jsonb_array_length(v_result -> 'documents')),
        null
    );
    return v_result;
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
    if public.is_staff() then
        raise exception 'forbidden: staff cannot withdraw member registration';
    end if;
    select * into v_submission from public.kyc_submissions
    where id = p_submission_id and member_id = v_uid for update;
    if not found or v_submission.status not in (
        'draft', 'submitted', 'in_review', 'needs_changes'
    ) then
        raise exception 'conflict: submission cannot be withdrawn';
    end if;
    update public.kyc_submissions set status = 'withdrawn'
    where id = p_submission_id returning * into v_submission;
    update public.members set status = 'draft' where id = v_uid
        and status = 'pending_review';
    perform public.write_audit(
        v_uid, 'kyc.withdrawn', 'kyc_submissions',
        p_submission_id::text, null, to_jsonb(v_submission), null
    );
    perform public.write_outbox(
        'kyc.withdrawn',
        jsonb_build_object('submission_id', p_submission_id, 'member_id', v_uid)
    );
    return jsonb_build_object('submission_id', v_submission.id, 'status', 'withdrawn');
end;
$$;

create or replace function public.guard_member_kyc_approval()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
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

drop trigger if exists members_require_kyc_approval on public.members;
create trigger members_require_kyc_approval
before update of status on public.members
for each row execute function public.guard_member_kyc_approval();

revoke all on function public.guard_member_kyc_approval() from public, anon, authenticated;
revoke all on function public.save_registration_draft(
    text, text, text, text, date, text, text, text, text, text, text, text, text
) from public, anon, authenticated;
revoke all on function public.register_kyc_document(
    uuid, text, text, text, bigint, jsonb
) from public, anon, authenticated;
revoke all on function public.submit_registration(uuid, uuid, boolean, text)
    from public, anon, authenticated;
revoke all on function public.review_document(uuid, text, text)
    from public, anon, authenticated;
revoke all on function public.decide_registration(uuid, text, text, uuid[])
    from public, anon, authenticated;
revoke all on function public.get_review_queue(text, integer)
    from public, anon, authenticated;
revoke all on function public.get_submission_detail(uuid)
    from public, anon, authenticated;
revoke all on function public.withdraw_submission(uuid)
    from public, anon, authenticated;
grant execute on function public.save_registration_draft(
    text, text, text, text, date, text, text, text, text, text, text, text, text
) to authenticated, service_role;
grant execute on function public.register_kyc_document(
    uuid, text, text, text, bigint, jsonb
) to authenticated, service_role;
grant execute on function public.submit_registration(uuid, uuid, boolean, text)
    to authenticated, service_role;
grant execute on function public.review_document(uuid, text, text) to authenticated, service_role;
grant execute on function public.decide_registration(uuid, text, text, uuid[])
    to authenticated, service_role;
grant execute on function public.get_review_queue(text, integer) to authenticated, service_role;
grant execute on function public.get_submission_detail(uuid) to authenticated, service_role;
grant execute on function public.withdraw_submission(uuid) to authenticated, service_role;

commit;
