-- Service-role demo seeding helpers. The accounts are created with the Auth
-- admin API by scripts/seed-demo-accounts.mjs, then these RPCs make one
-- member verified with holdings/course/notification, make one reviewer, and
-- create one realistic pending registration with placeholder JPEG documents.
-- Credentials never enter the database or this file.

begin;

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

create or replace function public.service_seed_demo_member(
    p_actor uuid,
    p_user_id uuid,
    p_full_name text,
    p_email text,
    p_phone text,
    p_town text,
    p_occupation text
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
    v_before jsonb;
    v_holding public.member_holdings;
    v_state public.share_state;
    v_before_state jsonb;
    v_share_ledger public.share_ledger;
    v_cash_ledger public.cash_ledger;
    v_delta bigint;
    v_amount numeric(18, 2);
    v_course public.courses;
    v_offering public.course_offerings;
    v_enrollment public.course_enrollments;
    v_notification public.notifications;
    v_notification_created boolean := false;
begin
    perform public.service_require_active_admin(p_actor);
    select * into v_member from public.members where id = p_user_id;
    if not found then
        raise exception 'validation_failed: demo member auth user not found';
    end if;
    if nullif(v_name, '') is null or v_email is null then
        raise exception 'validation_failed: demo member name and email are required';
    end if;

    select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) into v_before
    from (
        select jsonb_build_object(
            'member', to_jsonb(m),
            'roles', coalesce((select jsonb_agg(sr.role order by sr.role)
                from public.staff_roles as sr where sr.user_id = m.id), '[]'::jsonb)
        ) as t
        from public.members as m where m.id = p_user_id
    ) as existing;

    update public.members
    set full_name = v_name,
        email = v_email,
        phone = v_phone,
        town = coalesce(nullif(btrim(p_town), ''), town),
        occupation = coalesce(nullif(btrim(p_occupation), ''), occupation),
        status = 'verified',
        reviewed_by = p_actor,
        reviewed_at = clock_timestamp(),
        review_note = 'Demo account seeded',
        id_photo_path = null
    where id = p_user_id
    returning * into v_member;

    delete from public.staff_profiles where user_id = p_user_id;
    delete from public.staff_roles where user_id = p_user_id;
    update public.staff_duty_assignments
    set ended_at = clock_timestamp()
    where user_id = p_user_id and ended_at is null;

    -- Ensure a realistic share holding while preserving ledger/state integrity.
    select * into v_holding
    from public.member_holdings
    where member_id = p_user_id
    for update;
    v_delta := 25 - coalesce(v_holding.shares, 0);
    if v_delta > 0 then
        select * into v_state from public.share_state where id = 1 for update;
        if not found then
            raise exception 'server_error: share state missing';
        end if;
        if v_delta > v_state.authorized_shares - v_state.sold_shares then
            raise exception 'validation_failed: not enough authorized shares for demo seed';
        end if;
        v_before_state := to_jsonb(v_state);
        v_amount := round(v_delta * v_state.offer_price, 2);

        insert into public.share_ledger (
            member_id, kind, shares, price_per_share, amount,
            idempotency_key, created_by
        ) values (
            p_user_id, 'issue', v_delta, v_state.offer_price, v_amount,
            gen_random_uuid(), p_actor
        ) returning * into v_share_ledger;

        insert into public.cash_ledger (
            direction, category, amount, memo, payment_ref,
            ref_share_ledger_id, idempotency_key, created_by
        ) values (
            'in', 'share_purchase', v_amount, 'Demo share seeding',
            'DEMO-SEED', v_share_ledger.id, gen_random_uuid(), p_actor
        ) returning * into v_cash_ledger;

        update public.share_state
        set sold_shares = sold_shares + v_delta,
            sold_value = sold_value + v_amount,
            pooled_cash = pooled_cash + v_amount
        where id = 1;

        insert into public.member_holdings (member_id, shares)
        values (p_user_id, v_delta)
        on conflict (member_id) do update
        set shares = public.member_holdings.shares + excluded.shares;

        perform public.apply_state_change(
            p_actor, 'demo.seed_share_issue', 'member_holdings',
            p_user_id::text, v_before_state,
            jsonb_build_object(
                'shares_issued', v_delta,
                'price_per_share', public.format_money(v_state.offer_price),
                'amount', public.format_money(v_amount),
                'share_ledger_id', v_share_ledger.id,
                'cash_ledger_id', v_cash_ledger.id
            ),
            null, 'demo.account_seeded',
            jsonb_build_object('user_id', p_user_id, 'shares_issued', v_delta)
        );
    end if;

    -- Published demo course + approved enrollment.
    insert into public.courses (
        code, title, title_am, title_om, summary, description,
        category, status, created_by
    ) values (
        'demo-financial-literacy',
        'Financial literacy essentials',
        'የፋይናንስ እውቀት መሠረታዊ ነገሮች',
        'Barnoota faayidaa maallaqaa',
        'A short demo course on saving, shares and cooperative finance.',
        'Learn how member savings become share capital and how the cooperative shares value.',
        'financial_literacy', 'published', p_actor
    )
    on conflict (code) do update
    set status = 'published',
        updated_at = clock_timestamp()
    returning * into v_course;

    select * into v_offering
    from public.course_offerings
    where course_id = v_course.id and title = 'Demo orientation'
    order by created_at asc limit 1;
    if not found then
        insert into public.course_offerings (
            course_id, title, starts_on, ends_on, capacity, status, created_by
        ) values (
            v_course.id, 'Demo orientation', current_date, current_date + 90,
            100, 'open', p_actor
        ) returning * into v_offering;
    elsif v_offering.status <> 'open' then
        update public.course_offerings set status = 'open'
        where id = v_offering.id returning * into v_offering;
    end if;

    insert into public.course_enrollments (
        offering_id, member_id, status, decided_by, decided_at, decision_note
    ) values (
        v_offering.id, p_user_id, 'approved', p_actor, clock_timestamp(),
        'Demo enrollment'
    )
    on conflict (offering_id, member_id) do update
    set status = case
            when public.course_enrollments.status = 'completed' then 'completed'
            else 'approved' end,
        decided_by = coalesce(public.course_enrollments.decided_by, excluded.decided_by),
        decided_at = coalesce(public.course_enrollments.decided_at, excluded.decided_at),
        decision_note = coalesce(public.course_enrollments.decision_note, excluded.decision_note)
    returning * into v_enrollment;

    select * into v_notification
    from public.notifications
    where user_id = p_user_id and kind = 'demo_welcome'
    order by created_at asc limit 1;
    if not found then
        insert into public.notifications (user_id, kind, title, body, data)
        values (
            p_user_id,
            'demo_welcome',
            'Welcome to your demo account',
            'Your verified group account is ready with demo shares and a published course.',
            jsonb_build_object('course_id', v_course.id, 'offering_id', v_offering.id)
        ) returning * into v_notification;
        v_notification_created := true;
    end if;

    perform public.write_audit(
        p_actor, 'demo.member_seeded', 'members', p_user_id::text,
        v_before,
        jsonb_build_object(
            'user_id', p_user_id,
            'status', 'verified',
            'holding_shares', (select shares from public.member_holdings where member_id = p_user_id),
            'course_id', v_course.id,
            'offering_id', v_offering.id,
            'enrollment_id', v_enrollment.id,
            'notification_created', v_notification_created
        ),
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'member_no', v_member.member_no,
        'status', 'verified',
        'shares', (select shares from public.member_holdings where member_id = p_user_id),
        'course_id', v_course.id,
        'offering_id', v_offering.id,
        'enrollment_status', v_enrollment.status,
        'notification_created', v_notification_created
    );
end;
$$;

create or replace function public.service_seed_demo_reviewer(
    p_actor uuid,
    p_user_id uuid,
    p_full_name text,
    p_email text,
    p_phone text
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
    v_before jsonb;
begin
    perform public.service_require_active_admin(p_actor);
    if not exists (select 1 from auth.users where id = p_user_id) then
        raise exception 'validation_failed: reviewer auth user not found';
    end if;
    if nullif(v_name, '') is null or v_email is null then
        raise exception 'validation_failed: reviewer name and email are required';
    end if;

    select jsonb_build_object(
        'member', (select to_jsonb(m) from public.members as m where m.id = p_user_id),
        'roles', coalesce((select jsonb_agg(sr.role order by sr.role)
            from public.staff_roles as sr where sr.user_id = p_user_id), '[]'::jsonb),
        'profile', (select to_jsonb(sp) from public.staff_profiles as sp
                    where sp.user_id = p_user_id)
    ) into v_before;

    insert into public.members (
        id, full_name, email, phone, town, occupation, status,
        reviewed_by, reviewed_at, review_note
    ) values (
        p_user_id, v_name, v_email, v_phone, 'Addis Ababa',
        'Registration reviewer', 'verified', p_actor, clock_timestamp(),
        'Demo reviewer seeded'
    )
    on conflict (id) do update
    set full_name = excluded.full_name,
        email = excluded.email,
        phone = coalesce(excluded.phone, public.members.phone),
        status = 'verified',
        reviewed_by = p_actor,
        reviewed_at = clock_timestamp(),
        review_note = 'Demo reviewer seeded'
    returning * into v_member;

    delete from public.staff_roles where user_id = p_user_id;
    insert into public.staff_roles (user_id, role, granted_by)
    values (p_user_id, 'registration_reviewer', p_actor);
    update public.staff_duty_assignments
    set ended_at = clock_timestamp()
    where user_id = p_user_id and ended_at is null;

    insert into public.staff_profiles (
        user_id, display_name, title, phone, email, active, created_by
    ) values (
        p_user_id, v_name, 'Registration reviewer', v_phone, v_email, true, p_actor
    )
    on conflict (user_id) do update
    set display_name = excluded.display_name,
        title = excluded.title,
        phone = excluded.phone,
        email = excluded.email,
        active = true;

    perform public.write_audit(
        p_actor, 'demo.reviewer_seeded', 'staff_profiles', p_user_id::text,
        v_before,
        jsonb_build_object(
            'user_id', p_user_id, 'role', 'registration_reviewer',
            'active', true, 'member_no', v_member.member_no
        ),
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'member_no', v_member.member_no,
        'full_name', v_name,
        'email', v_email,
        'role', 'registration_reviewer',
        'active', true
    );
end;
$$;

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

revoke all on function public.service_seed_demo_member(uuid, uuid, text, text, text, text, text)
    from public, anon, authenticated;
revoke all on function public.service_seed_demo_reviewer(uuid, uuid, text, text, text)
    from public, anon, authenticated;
revoke all on function public.service_seed_demo_pending_registration(uuid, uuid, text, text, text, uuid, jsonb)
    from public, anon, authenticated;

grant execute on function public.service_seed_demo_member(uuid, uuid, text, text, text, text, text)
    to service_role;
grant execute on function public.service_seed_demo_reviewer(uuid, uuid, text, text, text)
    to service_role;
grant execute on function public.service_seed_demo_pending_registration(uuid, uuid, text, text, text, uuid, jsonb)
    to service_role;

commit;
