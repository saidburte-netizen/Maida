-- Maida operation roles/authorization deploy part 24
-- Source: supabase/migrations/20261223090400_demo_seed_helpers.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.service_seed_demo_pending_registration(
    p_actor uuid,
    p_user_id uuid,
    p_full_name text,
    p_email text,
    p_phone text,
    p_submission_id uuid,
    p_documents jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_name text := btrim(p_full_name);
    v_email text := lower(nullif(btrim(p_email), ''));
    v_phone text := nullif(btrim(p_phone), '');
    v_member public.members;
    v_submission public.kyc_submissions;
    v_doc record;
    v_doc_count integer := 0;
    v_path_count integer := 0;
    v_before jsonb;
begin
    perform public.service_require_active_admin(p_actor);
    if not exists (select 1 from auth.users where id = p_user_id) then
        raise exception 'validation_failed: pending demo auth user not found';
    end if;
    if nullif(v_name, '') is null or v_email is null then
        raise exception 'validation_failed: pending member name and email are required';
    end if;
    if p_submission_id is null then
        raise exception 'validation_failed: submission id is required';
    end if;
    if jsonb_typeof(p_documents) is distinct from 'array'
        or jsonb_array_length(p_documents) <> 3 then
        raise exception 'validation_failed: exactly three placeholder documents are required';
    end if;
    if exists (
        select 1 from public.kyc_submissions
        where member_id = p_user_id
          and status in ('submitted', 'in_review')
    ) then
        raise exception 'conflict: demo member already has a pending registration';
    end if;

    select count(distinct d.doc_type),
           count(distinct d.storage_path)
    into v_doc_count, v_path_count
    from jsonb_to_recordset(p_documents) as d(
        doc_type text, storage_path text, sha256 text, size_bytes bigint
    )
    where d.doc_type in ('id_front', 'id_back', 'liveness_selfie')
      and nullif(btrim(d.storage_path), '') is not null
      and d.sha256 ~ '^[0-9a-fA-F]{64}$'
      and d.size_bytes between 1 and 5242880
      and exists (
          select 1 from storage.objects as o
          where o.bucket_id = 'member-ids'
            and o.name = d.storage_path
            and o.metadata ->> 'mimetype' = 'image/jpeg'
            and nullif(o.metadata ->> 'size', '')::bigint = d.size_bytes
      );
    if v_doc_count <> 3 or v_path_count <> 3 then
        raise exception 'validation_failed: placeholder documents must be uploaded JPEGs with metadata';
    end if;

    insert into public.members (
        id, full_name, email, phone, town, occupation, status,
        reviewed_by, reviewed_at, review_note, id_photo_path
    ) values (
        p_user_id, v_name, v_email, v_phone, 'Adama', 'Small business owner',
        'pending_review', null, null, null,
        (
            select d.storage_path from jsonb_to_recordset(p_documents) as d(
                doc_type text, storage_path text, sha256 text, size_bytes bigint
            ) where d.doc_type = 'id_front' limit 1
        )
    )
    on conflict (id) do update
    set full_name = excluded.full_name,
        email = excluded.email,
        phone = coalesce(excluded.phone, public.members.phone),
        town = excluded.town,
        occupation = excluded.occupation,
        status = 'pending_review',
        reviewed_by = null,
        reviewed_at = null,
        review_note = null,
        id_photo_path = excluded.id_photo_path
    returning * into v_member;

    delete from public.staff_profiles where user_id = p_user_id;
    delete from public.staff_roles where user_id = p_user_id;
    update public.staff_duty_assignments
    set ended_at = clock_timestamp()
    where user_id = p_user_id and ended_at is null;

    select jsonb_build_object('member', to_jsonb(m)) into v_before
    from public.members as m where m.id = p_user_id;

    insert into public.kyc_submissions (
        id, member_id, version, status, submitted_at, consented_at, consent_version
    ) values (
        p_submission_id, p_user_id,
        coalesce((select max(version) from public.kyc_submissions
                  where member_id = p_user_id), 0) + 1,
        'submitted', clock_timestamp(), clock_timestamp(), 'demo-v1'
    ) returning * into v_submission;

    insert into public.members_kyc_profile (
        submission_id, member_id, date_of_birth, gender, id_type, id_number,
        region, zone, woreda, kebele, referrer_member_no
    ) values (
        v_submission.id, p_user_id, date '1994-06-15', 'female', 'fayida',
        'DEMO-' || substr(p_user_id::text, 1, 8),
        'Oromia', 'East Shewa', 'Adama', '03', null
    );

    insert into public.kyc_documents (
        submission_id, member_id, doc_type, storage_path, sha256,
        size_bytes, status, liveness_meta
    )
    select v_submission.id, p_user_id, d.doc_type, d.storage_path,
           lower(d.sha256), d.size_bytes, 'pending',
           case when d.doc_type = 'liveness_selfie'
                then jsonb_build_object('mock', true, 'seeded', true)
                else null end
    from jsonb_to_recordset(p_documents) as d(
        doc_type text, storage_path text, sha256 text, size_bytes bigint
    );

    perform public.write_audit(
        p_actor, 'demo.pending_registration_seeded', 'kyc_submissions',
        v_submission.id::text, v_before,
        jsonb_build_object(
            'submission_id', v_submission.id,
            'member_id', p_user_id,
            'status', 'submitted',
            'document_count', 3
        ),
        null
    );
    perform public.write_outbox(
        'kyc.submitted',
        jsonb_build_object(
            'submission_id', v_submission.id,
            'member_id', p_user_id,
            'version', v_submission.version,
            'demo', true
        )
    );

    return jsonb_build_object(
        'submission_id', v_submission.id,
        'member_id', p_user_id,
        'member_no', v_member.member_no,
        'status', v_submission.status,
        'version', v_submission.version,
        'document_count', 3
    );
end;
$$;

commit;
