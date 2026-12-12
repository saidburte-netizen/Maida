-- Maida SACCO · Part 4 of 10: KYC submit, list and review RPCs. Needs: parts 1 and 3.
-- Safe to re-run.
begin;

create or replace function public.submit_kyc_document(
    p_doc_type text,
    p_storage_path text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_status public.member_status;
    v_row public.kyc_documents;
begin
    select m.status into v_status from public.members as m where m.id = v_uid;
    if v_status is null then
        raise exception 'validation_failed: member profile not found';
    end if;
    if v_status = 'suspended' then
        raise exception 'forbidden: account is suspended';
    end if;
    if p_doc_type is null or p_doc_type not in (
        'national_id', 'kebele_id', 'passport', 'driving_license',
        'selfie', 'proof_of_address', 'other') then
        raise exception 'validation_failed: unknown document type';
    end if;
    if p_storage_path is null
       or split_part(p_storage_path, '/', 1) <> v_uid::text
       or length(p_storage_path) > 300 then
        raise exception 'validation_failed: storage path must start with your member id';
    end if;
    if exists (
        select 1 from public.kyc_documents as d
        where d.member_id = v_uid and d.doc_type = p_doc_type and d.status = 'approved'
    ) then
        raise exception 'validation_failed: this document type is already approved';
    end if;

    update public.kyc_documents
    set status = 'superseded'
    where member_id = v_uid and doc_type = p_doc_type and status = 'pending';

    insert into public.kyc_documents (member_id, doc_type, storage_path)
    values (v_uid, p_doc_type, p_storage_path)
    returning * into v_row;

    perform public.write_audit(v_uid, 'kyc.submitted', 'kyc_documents',
        v_row.id::text, null,
        jsonb_build_object('doc_type', v_row.doc_type, 'status', v_row.status), null);

    return jsonb_build_object('id', v_row.id, 'doc_type', v_row.doc_type,
        'status', v_row.status, 'created_at', v_row.created_at);
end;
$$;

create or replace function public.list_my_kyc_documents()
returns table (
    id uuid, doc_type text, status text, rejection_reason text,
    created_at timestamptz, reviewed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    return query
    select d.id, d.doc_type, d.status, d.rejection_reason, d.created_at, d.reviewed_at
    from public.kyc_documents as d
    where d.member_id = v_uid and d.status <> 'superseded'
    order by d.created_at desc;
end;
$$;

create or replace function public.list_kyc_queue(
    p_status text default 'pending',
    p_limit integer default 50,
    p_offset integer default 0
)
returns table (
    document_id uuid, member_id uuid, member_no text, full_name text,
    phone text, doc_type text, status text, storage_path text,
    created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(array['secretary', 'admin']::public.app_role[]);
    return query
    select d.id, d.member_id, m.member_no, m.full_name, m.phone, d.doc_type,
           d.status, d.storage_path, d.created_at
    from public.kyc_documents as d
    join public.members as m on m.id = d.member_id
    where (p_status is null or d.status = p_status)
    order by d.created_at asc
    limit least(greatest(coalesce(p_limit, 50), 1), 200)
    offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

create or replace function public.review_kyc_document(
    p_document_id uuid,
    p_decision text,
    p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin']::public.app_role[]);
    v_doc public.kyc_documents;
begin
    if p_decision not in ('approved', 'rejected') then
        raise exception 'validation_failed: decision must be approved or rejected';
    end if;
    if p_decision = 'rejected' and length(trim(coalesce(p_note, ''))) = 0 then
        raise exception 'validation_failed: a reason is required to reject';
    end if;

    select * into v_doc from public.kyc_documents as d
    where d.id = p_document_id for update;
    if not found then
        raise exception 'validation_failed: document not found';
    end if;
    if v_doc.member_id = v_uid then
        raise exception 'forbidden: a staff member cannot review their own document';
    end if;
    if v_doc.status <> 'pending' then
        raise exception 'validation_failed: document is already %', v_doc.status;
    end if;

    update public.kyc_documents
    set status = p_decision,
        rejection_reason = case when p_decision = 'rejected' then trim(p_note) end,
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp()
    where id = p_document_id
    returning * into v_doc;

    perform public.write_audit(v_uid, 'kyc.' || p_decision, 'kyc_documents',
        v_doc.id::text, null,
        jsonb_build_object('member_id', v_doc.member_id, 'doc_type', v_doc.doc_type,
            'status', v_doc.status), null);

    perform public.notify_user(v_doc.member_id, 'kyc.' || p_decision,
        case when p_decision = 'approved' then 'Document approved'
             else 'Document rejected' end,
        case when p_decision = 'approved' then 'Your ' || v_doc.doc_type || ' was approved.'
             else v_doc.rejection_reason end,
        jsonb_build_object('document_id', v_doc.id, 'doc_type', v_doc.doc_type));

    return jsonb_build_object('id', v_doc.id, 'status', v_doc.status,
        'reviewed_at', v_doc.reviewed_at);
end;
$$;

do $$
declare
    r record;
begin
    for r in
        select p.oid::regprocedure as sig
        from pg_proc as p
        join pg_namespace as n on n.oid = p.pronamespace
        where n.nspname = 'public'
          and p.proname = any (array[
              'submit_kyc_document',
              'list_my_kyc_documents',
              'list_kyc_queue',
              'review_kyc_document'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

commit;
