-- Permission matrix for the operational roles plus disabled-staff blocking
-- on member-facing reads. KYC registration reviewers may inspect and decide
-- submissions; cashiers may confirm/reject purchase requests; accountants
-- and finance managers may read the cash ledger and balance checks.

begin;

create or replace function public.is_disabled_staff(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1 from public.staff_roles as sr where sr.user_id = p_user_id
    ) and not public.is_active_staff(p_user_id);
$$;

create or replace function public.require_verified()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_status public.member_status;
begin
    if public.is_disabled_staff(v_uid) then
        raise exception 'forbidden: staff account is disabled';
    end if;
    if public.has_role('control_committee'::public.app_role) then
        raise exception 'forbidden: control committee is read-only';
    end if;
    select m.status into v_status
    from public.members as m
    where m.id = v_uid;
    if v_status is distinct from 'verified' then
        raise exception 'not_verified: member is not verified';
    end if;
    return v_uid;
end;
$$;

create or replace function public.require_state_reader()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_status public.member_status;
begin
    if public.is_disabled_staff(v_uid) then
        raise exception 'forbidden: staff account is disabled';
    end if;
    if public.has_any_role(
        array[
            'secretary', 'treasurer', 'board_chair', 'control_committee',
            'admin', 'registration_reviewer', 'support', 'cashier',
            'loan_officer', 'accountant', 'finance_manager'
        ]::public.app_role[]
    ) then
        return v_uid;
    end if;
    select m.status into v_status
    from public.members as m
    where m.id = v_uid;
    if v_status = 'verified' then
        return v_uid;
    end if;
    raise exception 'forbidden: verified member or staff role required';
end;
$$;

create or replace function public.require_balance_reader()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.has_any_role(
        array[
            'control_committee', 'treasurer', 'board_chair', 'admin',
            'accountant', 'finance_manager'
        ]::public.app_role[]
    ) then
        raise exception 'forbidden: balance check requires an authorised finance or oversight role';
    end if;
    return v_uid;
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
    v_uid uuid := public.require_staff(
        array['secretary', 'admin', 'registration_reviewer']::public.app_role[]
    );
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
    if v_submission.status not in ('submitted', 'in_review')
        or v_doc.status <> 'pending' then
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
        when exists (
            select 1 from (
                select distinct on (doc_type) doc_type, status
                from public.kyc_documents where submission_id = v_submission.id
                order by doc_type, created_at desc, id desc
            ) as latest where latest.status = 'rejected'
        ) then 'needs_changes'
        when exists (
            select 1 from (
                select distinct on (doc_type) doc_type, status
                from public.kyc_documents where submission_id = v_submission.id
                order by doc_type, created_at desc, id desc
            ) as latest where latest.status = 'pending'
        ) then 'in_review'
        else 'in_review' end,
        decision_reason = case when p_decision = 'rejected'
            then btrim(p_reason) else decision_reason end
    where id = v_submission.id;
    perform public.write_audit(
        v_uid, 'kyc.document_' || p_decision, 'kyc_documents',
        v_doc.id::text, null, to_jsonb(v_doc), null
    );
    perform public.write_outbox(
        'kyc.document_' || p_decision,
        jsonb_build_object(
            'submission_id', v_submission.id, 'member_id', v_doc.member_id
        )
    );
    return jsonb_build_object(
        'document_id', v_doc.id,
        'status', v_doc.status,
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
    perform public.require_staff(array['secretary', 'admin', 'registration_reviewer']::public.app_role[]);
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
    v_uid uuid := public.require_staff(array['secretary', 'admin', 'registration_reviewer']::public.app_role[]);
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

create or replace function public.get_kyc_submission_detail(p_submission_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_sub public.kyc_submissions;
begin
    perform public.require_staff(
        array['secretary', 'admin', 'registration_reviewer']::public.app_role[]
    );
    select * into v_sub from public.kyc_submissions
    where id = p_submission_id;
    if not found then
        raise exception 'validation_failed: submission not found';
    end if;
    return jsonb_build_object(
        'submission', jsonb_build_object(
            'id', v_sub.id,
            'member_id', v_sub.member_id,
            'status', v_sub.status,
            'version', v_sub.version,
            'submitted_at', public.iso_utc(v_sub.submitted_at),
            'decision_reason', v_sub.decision_reason
        ),
        'member', (
            select jsonb_build_object(
                'member_no', m.member_no,
                'full_name', m.full_name,
                'phone', m.phone,
                'email', m.email,
                'town', m.town,
                'occupation', m.occupation
            ) from public.members as m where m.id = v_sub.member_id
        ),
        'profile', (
            select to_jsonb(p) - 'submission_id' - 'member_id'
            from public.members_kyc_profile as p
            where p.submission_id = v_sub.id
        ),
        'documents', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', l.id,
                'doc_type', l.doc_type,
                'status', l.status,
                'storage_path', l.storage_path,
                'reject_reason', l.reject_reason,
                'liveness_meta', l.liveness_meta,
                'created_at', public.iso_utc(l.created_at)
            ) order by l.doc_type)
            from (
                select distinct on (doc_type) *
                from public.kyc_documents
                where submission_id = v_sub.id
                order by doc_type, created_at desc, id desc
            ) as l
        ), '[]'::jsonb)
    );
end;
$$;

create or replace function public.list_pending_requests()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_result jsonb;
begin
    perform public.require_staff(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin', 'cashier']::public.app_role[]
    );

    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'request_id', r.id,
                    'kind', r.kind,
                    'member_id', r.member_id,
                    'member_no', m.member_no,
                    'full_name', m.full_name,
                    'phone', m.phone,
                    'shares', r.shares,
                    'price_per_share', public.format_money(r.price_per_share),
                    'amount', public.format_money(r.amount),
                    'status', r.status,
                    'created_at', public.iso_utc(r.created_at)
                )
                order by r.created_at asc
            ),
            '[]'::jsonb
        )
    )
    into v_result
    from public.share_requests as r
    join public.members as m on m.id = r.member_id
    where r.status = 'pending' and r.kind = 'purchase';

    return v_result;
end;
$$;

create or replace function public.confirm_share_purchase(
    p_request_id uuid,
    p_cash_received numeric,
    p_payment_ref text,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'treasurer', 'admin', 'cashier']::public.app_role[]
    );
    v_existing jsonb;
    v_state public.share_state;
    v_before_state jsonb;
    v_request public.share_requests;
    v_before_request jsonb;
    v_member public.members;
    v_amount numeric(18, 2);
    v_price numeric(18, 2);
    v_share_ledger public.share_ledger;
    v_cash_ledger public.cash_ledger;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup(p_idempotency_key, 'confirm_share_purchase');
    if v_existing is not null then
        return v_existing;
    end if;

    if nullif(btrim(p_payment_ref), '') is null then
        raise exception 'validation_failed: payment reference is required';
    end if;
    if p_cash_received is null or p_cash_received <= 0 then
        raise exception 'validation_failed: cash received must be positive';
    end if;

    select * into v_state
    from public.share_state as s
    where s.id = 1
    for update;

    v_before_state := to_jsonb(v_state);

    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;

    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.kind <> 'purchase' then
        raise exception 'validation_failed: request is not a purchase';
    end if;
    if v_request.status <> 'pending' then
        raise exception 'validation_failed: request is already %', v_request.status;
    end if;

    select * into v_member
    from public.members as m
    where m.id = v_request.member_id;

    if not found or v_member.status <> 'verified' then
        raise exception 'not_verified: member must be verified before shares are issued';
    end if;

    if v_request.shares > v_state.authorized_shares - v_state.sold_shares then
        raise exception 'insufficient_remaining_shares: requested % but only % remain',
            v_request.shares, v_state.authorized_shares - v_state.sold_shares;
    end if;

    if v_state.sold_shares = 0 and v_state.pooled_cash <> 0 then
        raise exception 'validation_failed: pooled cash is % with no shares sold; clear it first',
            v_state.pooled_cash;
    end if;
    v_price := case when v_state.sold_shares = 0 then v_state.offer_price
                    else v_state.current_share_value end;
    v_amount := round(v_request.shares * v_price, 2);

    if p_cash_received < v_amount then
        raise exception 'insufficient_cash: cash received % is less than amount due %',
            p_cash_received, v_amount;
    end if;
    if p_cash_received > v_amount then
        raise exception 'validation_failed: cash received % exceeds amount due %',
            p_cash_received, v_amount;
    end if;

    v_before_request := to_jsonb(v_request);

    insert into public.share_ledger (
        member_id,
        kind,
        shares,
        price_per_share,
        amount,
        ref_request_id,
        idempotency_key,
        created_by
    )
    values (
        v_request.member_id,
        'issue',
        v_request.shares,
        v_price,
        v_amount,
        v_request.id,
        p_idempotency_key,
        v_uid
    )
    returning * into v_share_ledger;

    insert into public.cash_ledger (
        direction,
        category,
        amount,
        memo,
        payment_ref,
        ref_share_ledger_id,
        idempotency_key,
        created_by
    )
    values (
        'in',
        'share_purchase',
        v_amount,
        'Share purchase ' || v_request.id::text,
        btrim(p_payment_ref),
        v_share_ledger.id,
        p_idempotency_key,
        v_uid
    )
    returning * into v_cash_ledger;

    insert into public.member_holdings (member_id, shares)
    values (v_request.member_id, v_request.shares)
    on conflict (member_id) do update
    set shares = public.member_holdings.shares + excluded.shares;

    update public.member_holdings
    set updated_at = clock_timestamp()
    where member_id = v_request.member_id;

    update public.share_requests
    set
        status = 'confirmed',
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        cash_received = p_cash_received,
        payment_ref = btrim(p_payment_ref),
        share_ledger_id = v_share_ledger.id,
        cash_ledger_id = v_cash_ledger.id
    where id = v_request.id
    returning * into v_request;

    update public.share_state
    set
        sold_shares = sold_shares + v_share_ledger.shares,
        sold_value = sold_value + v_share_ledger.amount,
        pooled_cash = pooled_cash + v_cash_ledger.amount
    where id = 1;

    perform public.write_outbox(
        'cash.posted',
        jsonb_build_object(
            'cash_ledger_id', v_cash_ledger.id,
            'direction', v_cash_ledger.direction,
            'category', v_cash_ledger.category,
            'amount', public.format_money(v_cash_ledger.amount),
            'payment_ref', v_cash_ledger.payment_ref,
            'share_ledger_id', v_share_ledger.id,
            'posted_at', public.iso_utc(v_cash_ledger.created_at)
        )
    );

    perform public.apply_state_change(
        v_uid,
        'share.purchase_confirmed',
        'share_requests',
        v_request.id::text,
        jsonb_build_object('request', v_before_request, 'state', v_before_state),
        jsonb_build_object(
            'request', to_jsonb(v_request),
            'share_ledger_id', v_share_ledger.id,
            'cash_ledger_id', v_cash_ledger.id
        ),
        p_idempotency_key,
        'share.issued',
        jsonb_build_object(
            'member_id', v_request.member_id,
            'member_no', v_member.member_no,
            'request_id', v_request.id,
            'share_ledger_id', v_share_ledger.id,
            'shares', v_share_ledger.shares,
            'price_per_share', public.format_money(v_share_ledger.price_per_share),
            'amount', public.format_money(v_share_ledger.amount),
            'issued_at', public.iso_utc(v_share_ledger.created_at)
        )
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'status', v_request.status,
        'share_ledger_id', v_share_ledger.id,
        'cash_ledger_id', v_cash_ledger.id,
        'shares', v_share_ledger.shares,
        'price_per_share', public.format_money(v_share_ledger.price_per_share),
        'amount', public.format_money(v_share_ledger.amount),
        'version', (select s.version from public.share_state as s where s.id = 1),
        'confirmed_at', public.iso_utc(v_request.reviewed_at)
    );

    perform public.idempotency_store(p_idempotency_key, 'confirm_share_purchase', v_response);
    return v_response;
end;
$function$;

create or replace function public.reject_share_request(
    p_request_id uuid,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'treasurer', 'admin', 'cashier']::public.app_role[]
    );
    v_request public.share_requests;
    v_before jsonb;
    v_response jsonb;
begin
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: rejection reason is required';
    end if;

    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;

    if not found then
        raise exception 'validation_failed: share request not found';
    end if;

    if v_request.status = 'rejected' then
        return jsonb_build_object(
            'request_id', v_request.id,
            'status', v_request.status,
            'reason', v_request.rejection_reason,
            'rejected_at', public.iso_utc(v_request.reviewed_at)
        );
    end if;
    if v_request.status <> 'pending' then
        raise exception 'validation_failed: request is already %', v_request.status;
    end if;

    v_before := to_jsonb(v_request);

    update public.share_requests
    set
        status = 'rejected',
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        rejection_reason = btrim(p_reason)
    where id = p_request_id
    returning * into v_request;

    perform public.write_audit(
        v_uid,
        'share.request_rejected',
        'share_requests',
        v_request.id::text,
        v_before,
        to_jsonb(v_request),
        null
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'status', v_request.status,
        'reason', v_request.rejection_reason,
        'rejected_at', public.iso_utc(v_request.reviewed_at)
    );
    return v_response;
end;
$$;

-- Cash ledger list for admin screen. No begin/commit.
create or replace function public.list_cash_ledger(p_limit integer default 50)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_staff(array['admin','treasurer','board_chair','accountant','finance_manager']::public.app_role[]);
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', c.id,
      'direction', c.direction,
      'category', c.category,
      'amount', public.format_money(c.amount),
      'memo', c.memo,
      'payment_ref', c.payment_ref,
      'created_at', public.iso_utc(c.created_at),
      'created_by', c.created_by
    ) order by c.created_at desc)
    from (
      select * from public.cash_ledger order by created_at desc, id desc limit greatest(1, least(coalesce(p_limit,50), 200))
    ) c
  ), '[]'::jsonb);
end;
$$;

revoke all on function public.list_cash_ledger(integer) from public, anon;
grant execute on function public.list_cash_ledger(integer) to authenticated;


revoke all on function public.is_disabled_staff(uuid) from public, anon, authenticated;
grant execute on function public.is_disabled_staff(uuid) to service_role;

revoke all on function public.require_verified() from public, anon;
revoke all on function public.require_state_reader() from public, anon;
revoke all on function public.require_balance_reader() from public, anon;

grant execute on function public.review_document(uuid, text, text) to authenticated, service_role;
grant execute on function public.decide_registration(uuid, text, text, uuid[]) to authenticated, service_role;
grant execute on function public.get_review_queue(text, integer) to authenticated, service_role;
grant execute on function public.get_submission_detail(uuid) to authenticated, service_role;
grant execute on function public.get_kyc_submission_detail(uuid) to authenticated, service_role;
grant execute on function public.list_pending_requests() to authenticated, service_role;
grant execute on function public.confirm_share_purchase(uuid, numeric, text, uuid) to authenticated, service_role;
grant execute on function public.reject_share_request(uuid, text) to authenticated, service_role;
grant execute on function public.list_cash_ledger(integer) to authenticated, service_role;

commit;
