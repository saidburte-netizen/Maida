-- Maida SACCO: operational readiness fixes for KYC + legacy registration compatibility.
-- Forward-only, additive. No begin/commit.

-- ---------------------------------------------------------------------------
-- 1) Legacy complete_registration must allow needs_changes (old flow compat)
-- ---------------------------------------------------------------------------
create or replace function public.complete_registration(
    p_full_name text,
    p_email text,
    p_town text,
    p_occupation text,
    p_referrer_member_no text,
    p_id_photo_path text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_member public.members;
    v_referrer public.members;
    v_before jsonb;
begin
    select * into v_member
    from public.members as m
    where m.id = v_uid
    for update;

    if not found then
        raise exception 'forbidden: member profile not found';
    end if;

    -- Allow resubmission from draft/rejected/needs_changes.
    if v_member.status not in ('draft', 'rejected', 'needs_changes') then
        raise exception 'validation_failed: registration cannot be submitted in status %', v_member.status;
    end if;

    if nullif(btrim(p_full_name), '') is null or length(btrim(p_full_name)) < 3 then
        raise exception 'validation_failed: full name is required';
    end if;
    if v_member.phone is null or v_member.phone !~ '^\+?[0-9]{9,15}$' then
        raise exception 'validation_failed: a valid phone number is required';
    end if;
    if nullif(btrim(p_email), '') is null or p_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
        raise exception 'validation_failed: a valid email is required';
    end if;
    if nullif(btrim(p_town), '') is null then
        raise exception 'validation_failed: town is required';
    end if;
    if nullif(btrim(p_occupation), '') is null then
        raise exception 'validation_failed: occupation is required';
    end if;
    if nullif(btrim(p_id_photo_path), '') is null then
        raise exception 'validation_failed: id photo path is required';
    end if;
    if p_id_photo_path not like v_uid::text || '/%' then
        raise exception 'validation_failed: id photo must be stored under the member folder';
    end if;

    if nullif(btrim(p_referrer_member_no), '') is not null then
        select * into v_referrer
        from public.members as m
        where m.member_no = btrim(p_referrer_member_no);

        if not found then
            raise exception 'validation_failed: referrer member number not found';
        end if;
        if v_referrer.id = v_uid then
            raise exception 'validation_failed: a member cannot refer themselves';
        end if;
        if v_referrer.status <> 'verified' then
            raise exception 'validation_failed: referrer must be a verified member';
        end if;
    end if;

    v_before := to_jsonb(v_member);

    update public.members
    set
        full_name = btrim(p_full_name),
        email = lower(btrim(p_email)),
        town = btrim(p_town),
        occupation = btrim(p_occupation),
        referrer_member_id = v_referrer.id,
        id_photo_path = p_id_photo_path,
        status = 'pending_review'
    where id = v_uid
    returning * into v_member;

    perform public.write_audit(
        v_uid,
        'member.registration_completed',
        'members',
        v_uid::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    perform public.write_outbox(
        'member.registered',
        jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'registered_at', public.iso_utc(v_member.updated_at)
        )
    );

    return public.get_my_profile();
end;
$$;

-- ---------------------------------------------------------------------------
-- 2) Allow staff review_member to set needs_changes (additive compatibility)
-- ---------------------------------------------------------------------------
create or replace function public.review_member(
    p_member_id uuid,
    p_decision text,
    p_note text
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
    v_member public.members;
    v_before jsonb;
    v_status public.member_status;
    v_event_type text;
    v_response jsonb;
begin
    if p_decision not in ('verified', 'rejected', 'suspended', 'needs_changes') then
        raise exception 'validation_failed: decision must be verified, rejected, suspended or needs_changes';
    end if;
    if p_member_id = v_uid then
        raise exception 'forbidden: a staff member cannot review themselves';
    end if;

    v_status := p_decision::public.member_status;

    if v_status = 'suspended' and not public.has_role('admin'::public.app_role) then
        raise exception 'forbidden: only admin can suspend a member';
    end if;

    select * into v_member
    from public.members as m
    where m.id = p_member_id
    for update;

    if not found then
        raise exception 'validation_failed: member not found';
    end if;
    if v_member.status = 'draft' then
        raise exception 'validation_failed: member has not completed registration';
    end if;
    if v_status = 'verified' and v_member.status = 'verified' then
        return jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'reviewed_at', public.iso_utc(v_member.reviewed_at)
        );
    end if;

    v_before := to_jsonb(v_member);

    update public.members
    set
        status = v_status,
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        review_note = p_note
    where id = p_member_id
    returning * into v_member;

    v_event_type := case
        when v_status = 'verified' then 'member.verified'
        when v_status = 'needs_changes' then 'kyc.needs_changes'
        else 'member.rejected'
    end;

    perform public.write_audit(
        v_uid,
        'member.' || v_status::text,
        'members',
        v_member.id::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    perform public.write_outbox(
        v_event_type,
        jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'reviewed_at', public.iso_utc(v_member.reviewed_at),
            'note', p_note
        )
    );

    return jsonb_build_object(
        'member_id', v_member.id,
        'member_no', v_member.member_no,
        'status', v_member.status,
        'reviewed_at', public.iso_utc(v_member.reviewed_at)
    );
end;
$$;

-- ---------------------------------------------------------------------------
-- 3) Member-facing latest KYC submission lookup (for status/resubmit UI)
-- ---------------------------------------------------------------------------
create or replace function public.get_my_kyc_submission()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_submission public.kyc_submissions;
  v_docs jsonb;
  v_events jsonb;
begin
  select * into v_submission
  from public.kyc_submissions s
  where s.member_id = v_uid
  order by s.created_at desc, s.id desc
  limit 1;

  if not found then
    return jsonb_build_object('submission', null, 'documents', '[]'::jsonb, 'events', '[]'::jsonb);
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', d.id,
    'doc_type', d.doc_type,
    'storage_path', d.storage_path,
    'status', d.status,
    'reject_reason', d.reject_reason,
    'reviewed_at', public.iso_utc(d.reviewed_at),
    'created_at', public.iso_utc(d.created_at)
  ) order by d.created_at desc), '[]'::jsonb)
  into v_docs
  from public.kyc_documents d
  where d.submission_id = v_submission.id;

  select coalesce(jsonb_agg(jsonb_build_object(
    'event_type', e.event_type,
    'note', e.note,
    'payload', e.payload,
    'created_at', public.iso_utc(e.created_at)
  ) order by e.id desc), '[]'::jsonb)
  into v_events
  from public.kyc_submission_events e
  where e.submission_id = v_submission.id;

  return jsonb_build_object(
    'submission', jsonb_build_object(
      'id', v_submission.id,
      'status', v_submission.status,
      'submitted_at', public.iso_utc(v_submission.submitted_at),
      'decision_reason', v_submission.decision_reason,
      'created_at', public.iso_utc(v_submission.created_at)
    ),
    'documents', v_docs,
    'events', v_events
  );
end;
$$;

grant execute on function public.complete_registration(text, text, text, text, text, text) to authenticated, service_role;
grant execute on function public.review_member(uuid, text, text) to authenticated, service_role;
grant execute on function public.get_my_kyc_submission() to authenticated, service_role;
