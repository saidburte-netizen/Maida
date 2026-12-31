-- Member and staff RPCs for the share request chat and approval workflow.
-- All writes are single-transaction, audited, idempotent where required and
-- execute real issue/redeem ledger entries through approve_share_request.

begin;

create or replace function public.require_share_trade_reviewer()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.is_share_trade_reviewer(v_uid) then
        raise exception 'forbidden: share trade reviewer role is required';
    end if;
    return v_uid;
end;
$$;

create or replace function public.share_trade_request_json(
    p_request public.share_requests,
    p_unread integer default 0,
    p_member_name text default null,
    p_member_no text default null,
    p_assigned_name text default null
)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
    select jsonb_build_object(
        'id', p_request.id,
        'type', p_request.type,
        'request_type', p_request.type,
        'shares_requested', coalesce(p_request.shares_requested, p_request.shares),
        'shares', p_request.shares,
        'quoted_price', public.format_money(
            coalesce(p_request.quoted_price, p_request.price_per_share)
        ),
        'price_per_share', public.format_money(p_request.price_per_share),
        'amount', public.format_money(p_request.amount),
        'status', p_request.status,
        'assigned_to', p_request.assigned_to,
        'assigned_name', p_assigned_name,
        'member_id', p_request.member_id,
        'member_name', p_member_name,
        'member_no', p_member_no,
        'payment_reference', p_request.payment_reference,
        'rejection_reason', p_request.rejection_reason,
        'idempotency_key', p_request.idempotency_key,
        'approved_price', case
            when p_request.approved_price is null then null
            else public.format_money(p_request.approved_price) end,
        'approved_amount', case
            when p_request.approved_amount is null then null
            else public.format_money(p_request.approved_amount) end,
        'approved_by', p_request.approved_by,
        'approved_at', case when p_request.approved_at is null then null
            else public.iso_utc(p_request.approved_at) end,
        'second_confirmed_by', p_request.second_confirmed_by,
        'second_confirmed_at', case
            when p_request.second_confirmed_at is null then null
            else public.iso_utc(p_request.second_confirmed_at) end,
        'share_ledger_id', p_request.share_ledger_id,
        'cash_ledger_id', p_request.cash_ledger_id,
        'receipt_number', p_request.receipt_number,
        'reviewed_by', p_request.reviewed_by,
        'reviewed_at', case when p_request.reviewed_at is null then null
            else public.iso_utc(p_request.reviewed_at) end,
        'completed_at', case when p_request.completed_at is null then null
            else public.iso_utc(p_request.completed_at) end,
        'cancelled_at', case when p_request.cancelled_at is null then null
            else public.iso_utc(p_request.cancelled_at) end,
        'created_at', public.iso_utc(p_request.created_at),
        'updated_at', public.iso_utc(p_request.updated_at),
        'unread_count', coalesce(p_unread, 0)
    );
$$;

create or replace function public.add_share_request_system_message(
    p_request_id uuid,
    p_sender_id uuid,
    p_sender_role text,
    p_body text
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_id uuid;
begin
    insert into public.share_request_messages (
        request_id, sender_id, sender_role, body, is_system, read_at
    )
    values (
        p_request_id, p_sender_id, p_sender_role,
        left(coalesce(nullif(btrim(p_body), ''), 'Status updated'), 2000),
        true,
        clock_timestamp()
    )
    returning id into v_id;
    return v_id;
end;
$$;

create or replace function public.create_share_request(
    p_type text,
    p_shares bigint,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_verified();
    v_existing jsonb;
    v_state public.share_state;
    v_price numeric(18, 2);
    v_amount numeric(18, 2);
    v_request public.share_requests;
    v_response jsonb;
begin
    v_existing := public.idempotency_lookup(
        p_idempotency_key, 'create_share_request'
    );
    if v_existing is not null then
        return v_existing;
    end if;

    if p_type is null or p_type not in ('buy', 'sell') then
        raise exception 'validation_failed: request type must be buy or sell';
    end if;
    if p_shares is null or p_shares <= 0 then
        raise exception 'validation_failed: shares must be a positive whole number';
    end if;
    if p_shares > 1000000000 then
        raise exception 'validation_failed: shares quantity is too large';
    end if;
    if not public.setting_boolean('share_market_open', true) then
        raise exception 'market_closed: share trading is currently closed';
    end if;

    select * into v_state from public.share_state where id = 1 for update;
    if not found then
        raise exception 'server_error: share state missing';
    end if;

    if exists (
        select 1
        from public.share_requests as r
        where r.member_id = v_uid
          and r.type = p_type
          and r.status in ('open', 'in_review')
    ) then
        raise exception 'conflict: you already have an active % request', p_type;
    end if;

    if p_type = 'buy' then
        if p_shares > v_state.authorized_shares - v_state.sold_shares then
            raise exception 'insufficient_remaining_shares: requested % but only % remain',
                p_shares, v_state.authorized_shares - v_state.sold_shares;
        end if;
    else
        if coalesce((
            select h.shares
            from public.member_holdings as h
            where h.member_id = v_uid
        ), 0) < p_shares then
            raise exception 'insufficient_shares: you do not hold enough shares to sell';
        end if;
    end if;

    v_price := case
        when v_state.sold_shares = 0 then v_state.offer_price
        else v_state.current_share_value
    end;
    if v_price is null or v_price <= 0 then
        raise exception 'server_error: live share price is unavailable';
    end if;
    v_amount := round(p_shares * v_price, 2);

    insert into public.share_requests (
        member_id, kind, type, shares, shares_requested,
        price_per_share, quoted_price, amount, status, idempotency_key
    )
    values (
        v_uid,
        case p_type when 'buy' then 'purchase'::public.share_request_kind
            else 'redemption'::public.share_request_kind end,
        p_type,
        p_shares,
        p_shares,
        v_price,
        v_price,
        v_amount,
        'open'::public.request_status,
        p_idempotency_key
    )
    returning * into v_request;

    perform public.add_share_request_system_message(
        v_request.id,
        v_uid,
        'member',
        format(
            'New %s request for %s shares at quoted price ETB %s (estimated ETB %s). Final price is confirmed on approval.',
            p_type, p_shares, public.format_money(v_price),
            public.format_money(v_amount)
        )
    );
    perform public.write_audit(
        v_uid,
        'share.request_created',
        'share_requests',
        v_request.id::text,
        null,
        public.share_trade_request_json(v_request),
        null
    );
    perform public.write_outbox(
        'share.request_created',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_uid,
            'type', p_type,
            'shares', p_shares,
            'quoted_price', public.format_money(v_price),
            'amount', public.format_money(v_amount)
        )
    );

    v_response := public.share_trade_request_json(v_request);
    perform public.idempotency_store(
        p_idempotency_key, 'create_share_request', v_response
    );
    return v_response;
end;
$$;

create or replace function public.list_my_share_requests(
    p_status text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_items jsonb;
    v_counts jsonb;
begin
    if p_status is not null and p_status not in (
        'open', 'in_review', 'approved', 'rejected', 'cancelled', 'completed'
    ) then
        raise exception 'validation_failed: unsupported request status';
    end if;

    select coalesce(jsonb_agg(
        public.share_trade_request_json(
            r,
            (
                select count(*)::integer
                from public.share_request_messages as m
                where m.request_id = r.id
                  and m.sender_role = 'staff'
                  and m.read_at is null
            ),
            m.full_name,
            m.member_no,
            coalesce(sp.display_name, am.full_name, '')
        )
        order by r.created_at desc, r.id desc
    ), '[]'::jsonb)
    into v_items
    from public.share_requests as r
    join public.members as m on m.id = r.member_id
    left join public.staff_profiles as sp on sp.user_id = r.assigned_to
    left join public.members as am on am.id = r.assigned_to
    where r.member_id = v_uid
      and r.type in ('buy', 'sell')
      and r.status in (
          'open', 'in_review', 'approved', 'rejected', 'cancelled', 'completed'
      )
      and (p_status is null or r.status::text = p_status);

    select jsonb_build_object(
        'open', count(*) filter (where r.status = 'open'),
        'in_review', count(*) filter (where r.status = 'in_review'),
        'completed', count(*) filter (where r.status = 'completed'),
        'rejected', count(*) filter (where r.status = 'rejected'),
        'cancelled', count(*) filter (where r.status = 'cancelled')
    )
    into v_counts
    from public.share_requests as r
    where r.member_id = v_uid
      and r.type in ('buy', 'sell');

    return jsonb_build_object(
        'items', v_items,
        'counts', v_counts,
        'total', jsonb_array_length(v_items)
    );
end;
$$;

create or replace function public.get_share_request_detail(p_request_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_unread integer := 0;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if not public.can_access_share_request(p_request_id, v_uid) then
        raise exception 'forbidden: you cannot access this share request';
    end if;

    if v_request.member_id = v_uid then
        select count(*)::integer into v_unread
        from public.share_request_messages as m
        where m.request_id = p_request_id
          and m.sender_role = 'staff'
          and m.read_at is null;
    else
        select count(*)::integer into v_unread
        from public.share_request_messages as m
        where m.request_id = p_request_id
          and m.sender_role = 'member'
          and m.read_at is null;
    end if;

    return public.share_trade_request_json(
        v_request,
        v_unread,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        coalesce(
            (select sp.display_name from public.staff_profiles as sp
                where sp.user_id = v_request.assigned_to),
            (select m.full_name from public.members as m
                where m.id = v_request.assigned_to),
            ''
        )
    );
end;
$$;

create or replace function public.list_share_request_messages(
    p_request_id uuid,
    p_mark_read boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_items jsonb;
    v_unread integer := 0;
    v_is_member boolean;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if not public.can_access_share_request(p_request_id, v_uid) then
        raise exception 'forbidden: you cannot access this share request';
    end if;
    v_is_member := v_request.member_id = v_uid;

    if coalesce(p_mark_read, true) then
        update public.share_request_messages
        set read_at = clock_timestamp()
        where request_id = p_request_id
          and read_at is null
          and (
              (v_is_member and sender_role = 'staff')
              or (not v_is_member and sender_role = 'member')
          );
    end if;

    select count(*)::integer into v_unread
    from public.share_request_messages as m
    where m.request_id = p_request_id
      and m.read_at is null
      and (
          (v_is_member and m.sender_role = 'staff')
          or (not v_is_member and m.sender_role = 'member')
      );

    select coalesce(jsonb_agg(
        jsonb_build_object(
            'id', m.id,
            'request_id', m.request_id,
            'sender_id', m.sender_id,
            'sender_role', m.sender_role,
            'sender_name', coalesce(
                nullif(sp.display_name, ''),
                nullif(mem.full_name, ''),
                case when m.sender_role = 'staff' then 'SACCO staff' else 'Member' end
            ),
            'body', m.body,
            'attachment_path', m.attachment_path,
            'is_system', m.is_system,
            'created_at', public.iso_utc(m.created_at),
            'read_at', case when m.read_at is null then null
                else public.iso_utc(m.read_at) end
        )
        order by m.created_at asc, m.id asc
    ), '[]'::jsonb)
    into v_items
    from public.share_request_messages as m
    left join public.staff_profiles as sp on sp.user_id = m.sender_id
    left join public.members as mem on mem.id = m.sender_id
    where m.request_id = p_request_id;

    return jsonb_build_object(
        'items', v_items,
        'request_id', p_request_id,
        'unread_count', v_unread
    );
end;
$$;

create or replace function public.send_share_request_message(
    p_request_id uuid,
    p_body text,
    p_attachment_path text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_body text := btrim(coalesce(p_body, ''));
    v_path text := nullif(btrim(coalesce(p_attachment_path, '')), '');
    v_role text;
    v_limit integer;
    v_recent integer;
    v_message public.share_request_messages;
    v_response jsonb;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if not public.can_access_share_request(p_request_id, v_uid) then
        raise exception 'forbidden: you cannot access this share request';
    end if;
    if v_request.status in (
        'completed'::public.request_status,
        'rejected'::public.request_status,
        'cancelled'::public.request_status,
        'confirmed'::public.request_status
    ) then
        raise exception 'conflict: this share request is closed';
    end if;
    if v_body = '' and v_path is null then
        raise exception 'validation_failed: message or attachment is required';
    end if;
    if v_path is null then
        v_path := null;
    end if;
    if v_path is not null then
        if length(v_path) > 600
            or position('..' in v_path) > 0
            or v_path not like (p_request_id::text || '/%')
        then
            raise exception 'validation_failed: attachment path is invalid';
        end if;
    end if;
    if v_body = '' and v_path is not null then
        v_body := 'Attached proof';
    end if;
    if length(v_body) > 2000 then
        raise exception 'validation_failed: message is too long';
    end if;

    v_limit := least(greatest(
        coalesce(public.setting_numeric('share_message_rate_limit', 30), 30)::integer,
        1
    ), 200);
    select count(*)::integer into v_recent
    from public.share_request_messages as m
    where m.sender_id = v_uid
      and not m.is_system
      and m.created_at > clock_timestamp() - interval '10 minutes';
    if v_recent >= v_limit then
        raise exception 'rate_limited: too many messages; please wait before sending more';
    end if;

    v_role := case when v_request.member_id = v_uid then 'member' else 'staff' end;
    insert into public.share_request_messages (
        request_id, sender_id, sender_role, body, attachment_path
    )
    values (p_request_id, v_uid, v_role, v_body, v_path)
    returning * into v_message;

    perform public.write_audit(
        v_uid,
        'share.request_message_sent',
        'share_request_messages',
        v_message.id::text,
        null,
        jsonb_build_object(
            'request_id', p_request_id,
            'sender_role', v_role,
            'has_attachment', v_path is not null,
            'is_system', false
        ),
        null
    );
    perform public.write_outbox(
        'share.request_message',
        jsonb_build_object(
            'request_id', p_request_id,
            'message_id', v_message.id,
            'member_id', v_request.member_id,
            'sender_id', v_uid,
            'sender_role', v_role,
            'attachment_path', v_path,
            'created_at', public.iso_utc(v_message.created_at)
        )
    );

    if v_role = 'staff' then
        perform public.notify_user(
            v_request.member_id,
            'share.request_message',
            'New message on your share request',
            left(v_body, 160),
            jsonb_build_object(
                'request_id', p_request_id,
                'message_id', v_message.id,
                'type', v_request.type,
                'status', v_request.status
            )
        );
    elsif v_request.assigned_to is not null and v_request.assigned_to <> v_uid then
        perform public.notify_user(
            v_request.assigned_to,
            'share.request_message',
            'Member replied on a share request',
            left(v_body, 160),
            jsonb_build_object(
                'request_id', p_request_id,
                'message_id', v_message.id,
                'type', v_request.type,
                'status', v_request.status
            )
        );
    end if;

    v_response := jsonb_build_object(
        'id', v_message.id,
        'request_id', v_message.request_id,
        'sender_id', v_message.sender_id,
        'sender_role', v_message.sender_role,
        'sender_name', coalesce(
            (select nullif(sp.display_name, '') from public.staff_profiles as sp
                where sp.user_id = v_uid),
            (select nullif(m.full_name, '') from public.members as m
                where m.id = v_uid),
            case when v_role = 'staff' then 'SACCO staff' else 'Member' end
        ),
        'body', v_message.body,
        'attachment_path', v_message.attachment_path,
        'is_system', v_message.is_system,
        'created_at', public.iso_utc(v_message.created_at),
        'read_at', null
    );
    return v_response;
end;
$$;

create or replace function public.cancel_share_request(p_request_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_request public.share_requests;
    v_before jsonb;
    v_response jsonb;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.member_id <> v_uid then
        raise exception 'forbidden: only the member who owns this request can cancel it';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        status = 'cancelled'::public.request_status,
        cancelled_at = clock_timestamp()
    where id = p_request_id
    returning * into v_request;

    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'member',
        format('Request cancelled by member (%s shares).', v_request.shares_requested)
    );
    perform public.write_audit(
        v_uid, 'share.request_cancelled', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    perform public.write_outbox(
        'share.request_cancelled',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_request.member_id
        )
    );
    if v_request.assigned_to is not null and v_request.assigned_to <> v_uid then
        perform public.notify_user(
            v_request.assigned_to,
            'share.request_cancelled',
            'Share request cancelled',
            format('%s cancelled a %s request for %s shares.',
                coalesce((select m.full_name from public.members as m
                    where m.id = v_request.member_id), 'Member'),
                v_request.type, v_request.shares_requested),
            jsonb_build_object(
                'request_id', v_request.id,
                'status', 'cancelled'
            )
        );
    end if;

    v_response := public.share_trade_request_json(v_request);
    return v_response;
end;
$$;

create or replace function public.take_share_request(p_request_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_before jsonb;
    v_changed boolean := false;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    if v_request.assigned_to is not null
        and v_request.assigned_to <> v_uid
        and not public.has_role('admin'::public.app_role)
    then
        raise exception 'conflict: request is assigned to another reviewer';
    end if;
    begin
        v_changed := v_request.status <> 'in_review'
            or v_request.assigned_to is distinct from v_uid;
    end;
    if v_request.assigned_to is distinct from v_uid
        or v_request.status <> 'in_review'
    then
        v_before := to_jsonb(v_request);
        update public.share_requests
        set
            status = 'in_review'::public.request_status,
            assigned_to = v_uid
        where id = p_request_id
        returning * into v_request;
        perform public.write_audit(
            v_uid, 'share.request_taken', 'share_requests',
            v_request.id::text, v_before, to_jsonb(v_request), null
        );
        perform public.write_outbox(
            'share.request_taken',
            jsonb_build_object(
                'request_id', v_request.id,
                'assigned_to', v_uid,
                'member_id', v_request.member_id
            )
        );
        perform public.add_share_request_system_message(
            v_request.id, v_uid, 'staff',
            'Your request is now under review by SACCO staff.'
        );
        perform public.notify_user(
            v_request.member_id,
            'share.request_status',
            'Share request under review',
            format('Your %s request for %s shares is now under review.',
                v_request.type, v_request.shares_requested),
            jsonb_build_object(
                'request_id', v_request.id,
                'status', 'in_review'
            )
        );
    end if;
    return public.share_trade_request_json(
        v_request,
        0,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        coalesce(
            (select sp.display_name from public.staff_profiles as sp
                where sp.user_id = v_request.assigned_to),
            (select m.full_name from public.members as m
                where m.id = v_request.assigned_to),
            ''
        )
    );
end;
$$;

create or replace function public.assign_share_request(
    p_request_id uuid,
    p_assignee_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_request public.share_requests;
    v_before jsonb;
    v_name text;
begin
    if p_assignee_id is null or not public.is_active_staff(p_assignee_id) then
        raise exception 'validation_failed: assignee must be an active staff account';
    end if;
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;

    insert into public.share_trade_reviewers (user_id, granted_by)
    values (p_assignee_id, v_uid)
    on conflict (user_id) do nothing;

    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        assigned_to = p_assignee_id,
        status = 'in_review'::public.request_status
    where id = p_request_id
    returning * into v_request;

    perform public.write_audit(
        v_uid, 'share.request_assigned', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    perform public.write_outbox(
        'share.request_assigned',
        jsonb_build_object(
            'request_id', v_request.id,
            'assigned_to', p_assignee_id,
            'member_id', v_request.member_id
        )
    );
    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'staff',
        'Your request is now being reviewed by SACCO staff.'
    );
    perform public.notify_user(
        p_assignee_id,
        'share.request_assigned',
        'Share request assigned to you',
        format('%s request for %s shares was assigned to you by an admin.',
            v_request.type, v_request.shares_requested),
        jsonb_build_object('request_id', v_request.id, 'status', 'in_review')
    );
    perform public.notify_user(
        v_request.member_id,
        'share.request_status',
        'Share request under review',
        format('Your %s request for %s shares is now under review.',
            v_request.type, v_request.shares_requested),
        jsonb_build_object('request_id', v_request.id, 'status', 'in_review')
    );

    select coalesce(sp.display_name, m.full_name, '')
    into v_name
    from public.staff_roles as sr
    left join public.staff_profiles as sp on sp.user_id = sr.user_id
    left join public.members as m on m.id = sr.user_id
    where sr.user_id = p_assignee_id
    limit 1;

    return public.share_trade_request_json(
        v_request,
        0,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        coalesce(v_name, '')
    );
end;
$$;

create or replace function public.set_share_trade_reviewer(
    p_user_id uuid,
    p_enabled boolean
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
begin
    if p_user_id is null or not public.is_active_staff(p_user_id) then
        raise exception 'validation_failed: user must be an active staff account';
    end if;
    if coalesce(p_enabled, false) then
        insert into public.share_trade_reviewers (user_id, granted_by)
        values (p_user_id, v_uid)
        on conflict (user_id) do update
        set granted_by = excluded.granted_by, granted_at = clock_timestamp();
    else
        delete from public.share_trade_reviewers where user_id = p_user_id;
    end if;
    perform public.write_audit(
        v_uid,
        case when coalesce(p_enabled, false)
            then 'share.reviewer_granted' else 'share.reviewer_revoked' end,
        'share_trade_reviewers',
        p_user_id::text,
        null,
        jsonb_build_object('enabled', coalesce(p_enabled, false)),
        null
    );
    return jsonb_build_object(
        'user_id', p_user_id,
        'enabled', coalesce(p_enabled, false),
        'reviewer', public.is_share_trade_reviewer(p_user_id)
    );
end;
$$;

create or replace function public.list_share_trade_reviewers()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_response jsonb;
begin
    perform public.require_staff(array['admin']::public.app_role[]);
    select coalesce(jsonb_agg(jsonb_build_object(
        'user_id', s.user_id,
        'display_name', s.display_name,
        'email', s.email,
        'roles', s.roles,
        'active', s.active,
        'reviewer', public.is_share_trade_reviewer(s.user_id)
    ) order by s.display_name), '[]'::jsonb)
    into v_response
    from (
        select
            sr.user_id,
            coalesce(sp.display_name, m.full_name, '(no name)') as display_name,
            coalesce(sp.email, m.email, u.email::text) as email,
            array_agg(distinct sr.role::text order by sr.role::text) as roles,
            coalesce(sp.active, true) as active
        from public.staff_roles as sr
        left join public.staff_profiles as sp on sp.user_id = sr.user_id
        left join public.members as m on m.id = sr.user_id
        left join auth.users as u on u.id = sr.user_id
        group by sr.user_id, sp.display_name, m.full_name, sp.email,
            m.email, u.email, sp.active
    ) as s;
    return jsonb_build_object('items', v_response);
end;
$$;

create or replace function public.set_share_request_payment_reference(
    p_request_id uuid,
    p_payment_reference text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_ref text := nullif(btrim(coalesce(p_payment_reference, '')), '');
    v_before jsonb;
begin
    if v_ref is null or length(v_ref) > 120 then
        raise exception 'validation_failed: payment reference is required and must be at most 120 characters';
    end if;
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set payment_reference = v_ref, payment_ref = v_ref
    where id = p_request_id
    returning * into v_request;
    perform public.write_audit(
        v_uid, 'share.request_payment_reference_set', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    return public.share_trade_request_json(v_request);
end;
$$;

create or replace function public.confirm_share_request_approval(
    p_request_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_before jsonb;
begin
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    if v_request.second_confirmed_by is not null
        and v_request.second_confirmed_by <> v_uid
    then
        raise exception 'conflict: request already has a second confirmation';
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        second_confirmed_by = v_uid,
        second_confirmed_at = clock_timestamp()
    where id = p_request_id
    returning * into v_request;
    perform public.write_audit(
        v_uid, 'share.request_second_confirmed', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    return public.share_trade_request_json(
        v_request,
        0,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        ''
    );
end;
$$;

create or replace function public.reject_share_trade_request(
    p_request_id uuid,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_request public.share_requests;
    v_reason text := btrim(coalesce(p_reason, ''));
    v_before jsonb;
begin
    if v_reason = '' then
        raise exception 'validation_failed: rejection reason is required';
    end if;
    if length(v_reason) > 1000 then
        raise exception 'validation_failed: rejection reason is too long';
    end if;
    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status = 'rejected' then
        return public.share_trade_request_json(v_request);
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;
    v_before := to_jsonb(v_request);
    update public.share_requests
    set
        status = 'rejected'::public.request_status,
        rejection_reason = v_reason,
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        assigned_to = coalesce(assigned_to, v_uid)
    where id = p_request_id
    returning * into v_request;

    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'staff',
        format('Request rejected: %s', v_reason)
    );
    perform public.write_audit(
        v_uid, 'share.request_rejected_trade', 'share_requests',
        v_request.id::text, v_before, to_jsonb(v_request), null
    );
    perform public.write_outbox(
        'share.request_rejected',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_request.member_id,
            'reason', v_reason
        )
    );
    perform public.notify_user(
        v_request.member_id,
        'share.request_status',
        'Share request rejected',
        v_reason,
        jsonb_build_object(
            'request_id', v_request.id,
            'status', 'rejected',
            'reason', v_reason
        )
    );
    return public.share_trade_request_json(
        v_request,
        0,
        (select m.full_name from public.members as m where m.id = v_request.member_id),
        (select m.member_no from public.members as m where m.id = v_request.member_id),
        ''
    );
end;
$$;

create or replace function public.list_share_trade_requests(
    p_filter text default 'open',
    p_limit integer default 100
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_filter text := coalesce(p_filter, 'open');
    v_limit integer := least(greatest(coalesce(p_limit, 100), 1), 200);
    v_items jsonb;
    v_counts jsonb;
    v_unread_total integer;
begin
    if v_filter not in (
        'open', 'in_review', 'mine', 'completed', 'rejected', 'cancelled', 'all'
    ) then
        raise exception 'validation_failed: unsupported inbox filter';
    end if;

    select coalesce(jsonb_agg(
        public.share_trade_request_json(
            r,
            (
                select count(*)::integer
                from public.share_request_messages as m
                where m.request_id = r.id
                  and m.sender_role = 'member'
                  and m.read_at is null
            ),
            mem.full_name,
            mem.member_no,
            coalesce(sp.display_name, am.full_name, '')
        )
        order by
            case r.status when 'open' then 0 when 'in_review' then 1 else 2 end,
            r.created_at asc,
            r.id asc
    ), '[]'::jsonb)
    into v_items
    from (
        select *
        from public.share_requests as r
        where r.type in ('buy', 'sell')
          and (
              (v_filter = 'open' and r.status = 'open')
              or (v_filter = 'in_review' and r.status = 'in_review')
              or (v_filter = 'mine' and r.assigned_to = v_uid
                  and r.status in ('open', 'in_review'))
              or (v_filter = 'completed' and r.status = 'completed')
              or (v_filter = 'rejected' and r.status = 'rejected')
              or (v_filter = 'cancelled' and r.status = 'cancelled')
              or v_filter = 'all'
          )
        order by r.created_at asc, r.id asc
        limit v_limit
    ) as r
    join public.members as mem on mem.id = r.member_id
    left join public.staff_profiles as sp on sp.user_id = r.assigned_to
    left join public.members as am on am.id = r.assigned_to;

    select jsonb_build_object(
        'open', count(*) filter (where r.status = 'open'),
        'in_review', count(*) filter (where r.status = 'in_review'),
        'mine', count(*) filter (
            where r.assigned_to = v_uid and r.status in ('open', 'in_review')
        ),
        'completed', count(*) filter (where r.status = 'completed')
    )
    into v_counts
    from public.share_requests as r
    where r.type in ('buy', 'sell');

    select count(*)::integer into v_unread_total
    from public.share_request_messages as m
    join public.share_requests as r on r.id = m.request_id
    where m.sender_role = 'member'
      and m.read_at is null
      and r.type in ('buy', 'sell');

    return jsonb_build_object(
        'items', v_items,
        'counts', v_counts,
        'unread_total', v_unread_total,
        'filter', v_filter,
        'total', jsonb_array_length(v_items)
    );
end;
$$;

create or replace function public.approve_share_request(
    p_request_id uuid,
    p_idempotency_key uuid,
    p_payment_reference text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_share_trade_reviewer();
    v_existing jsonb;
    v_state public.share_state;
    v_before_state jsonb := '{}'::jsonb;
    v_request public.share_requests;
    v_before_request jsonb := '{}'::jsonb;
    v_member public.members;
    v_holding public.member_holdings;
    v_price numeric(18, 2);
    v_amount numeric(18, 2);
    v_payment_ref text;
    v_limit_text text;
    v_limit numeric;
    v_receipt text;
    v_share_ledger public.share_ledger;
    v_cash_ledger public.cash_ledger;
    v_new_state public.share_state;
    v_response jsonb;
    v_body text;
    v_event_type text;
    v_action text;
begin
    v_existing := public.idempotency_lookup(
        p_idempotency_key, 'approve_share_request'
    );
    if v_existing is not null then
        return v_existing;
    end if;

    if not public.setting_boolean('share_market_open', true) then
        raise exception 'market_closed: share trading is currently closed';
    end if;

    select * into v_state from public.share_state where id = 1 for update;
    if not found then
        raise exception 'server_error: share state missing';
    end if;
    v_before_state := to_jsonb(v_state);

    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;
    if not found then
        raise exception 'validation_failed: share request not found';
    end if;
    if v_request.type not in ('buy', 'sell') then
        raise exception 'validation_failed: not a trade request';
    end if;
    if v_request.status = 'completed' then
        raise exception 'conflict: request is already completed';
    end if;
    if v_request.status not in ('open', 'in_review') then
        raise exception 'conflict: request is already %', v_request.status;
    end if;

    select * into v_member from public.members where id = v_request.member_id;
    if not found or v_member.status <> 'verified' then
        raise exception 'not_verified: member must be verified before a trade is approved';
    end if;

    v_price := case
        when v_state.sold_shares = 0 then v_state.offer_price
        else v_state.current_share_value
    end;
    if v_price is null or v_price <= 0 then
        raise exception 'server_error: live share price is unavailable';
    end if;
    v_amount := round(v_request.shares_requested * v_price, 2);

    select (s.value #>> '{}') into v_limit_text
    from public.app_settings as s
    where s.key = 'share_approval_limit_etb';
    if not found then
        raise exception 'server_error: share approval limit setting is missing';
    end if;
    v_limit := coalesce(nullif(v_limit_text, '')::numeric, 0);
    if v_limit > 0 and v_amount > v_limit then
        if v_request.second_confirmed_by is null
            or v_request.second_confirmed_by = v_uid
        then
            raise exception 'second_confirmation_required: approval above ETB % needs confirmation by a second staff member',
                public.format_money(v_limit);
        end if;
    end if;

    v_payment_ref := coalesce(
        nullif(btrim(coalesce(p_payment_reference, '')), ''),
        nullif(btrim(coalesce(v_request.payment_reference, '')), ''),
        nullif(btrim(coalesce(v_request.payment_ref, '')), '')
    );
    if v_request.type = 'buy' then
        if v_payment_ref is null then
            raise exception 'validation_failed: payment reference is required to approve a buy request';
        end if;
        if v_state.sold_shares = 0 and v_state.pooled_cash <> 0 then
            raise exception 'validation_failed: pooled cash is % with no shares sold; clear it first',
                v_state.pooled_cash;
        end if;
        if v_request.shares_requested
            > v_state.authorized_shares - v_state.sold_shares
        then
            raise exception 'insufficient_remaining_shares: requested % but only % remain',
                v_request.shares_requested,
                v_state.authorized_shares - v_state.sold_shares;
        end if;
    else
        if v_payment_ref is null then
            v_payment_ref := 'SALE-' || upper(
                substr(replace(v_request.id::text, '-', ''), 1, 12)
            );
        end if;
        select * into v_holding
        from public.member_holdings as h
        where h.member_id = v_request.member_id
        for update;
        if not found or v_holding.shares < v_request.shares_requested then
            raise exception 'insufficient_shares: member holds % shares but % requested',
                coalesce(v_holding.shares, 0), v_request.shares_requested;
        end if;
        if v_state.pooled_cash < v_amount then
            raise exception 'insufficient_cash: redemption needs % but pooled cash is %',
                v_amount, v_state.pooled_cash;
        end if;
    end if;

    v_before_request := to_jsonb(v_request);
    v_receipt := 'SHR-'
        || to_char(clock_timestamp() at time zone 'UTC', 'YYYYMMDD')
        || '-' || upper(substr(replace(v_request.id::text, '-', ''), 1, 12));

    if v_request.type = 'buy' then
        insert into public.share_ledger (
            member_id, kind, shares, price_per_share, amount,
            ref_request_id, idempotency_key, created_by
        )
        values (
            v_request.member_id, 'issue', v_request.shares_requested,
            v_price, v_amount, v_request.id, p_idempotency_key, v_uid
        )
        returning * into v_share_ledger;

        insert into public.cash_ledger (
            direction, category, amount, memo, payment_ref,
            ref_share_ledger_id, idempotency_key, created_by
        )
        values (
            'in', 'share_purchase', v_amount,
            'Trade request purchase ' || v_request.id::text,
            v_payment_ref, v_share_ledger.id, p_idempotency_key, v_uid
        )
        returning * into v_cash_ledger;

        insert into public.member_holdings (member_id, shares)
        values (v_request.member_id, v_request.shares_requested)
        on conflict (member_id) do update
        set
            shares = public.member_holdings.shares + excluded.shares,
            updated_at = clock_timestamp();

        update public.share_state
        set
            sold_shares = sold_shares + v_request.shares_requested,
            sold_value = sold_value + v_amount,
            pooled_cash = pooled_cash + v_amount
        where id = 1;
        v_event_type := 'share.issued';
        v_action := 'share.request_buy_approved';
    else
        insert into public.share_ledger (
            member_id, kind, shares, price_per_share, amount,
            ref_request_id, idempotency_key, created_by
        )
        values (
            v_request.member_id, 'redeem', -v_request.shares_requested,
            v_price, -v_amount, v_request.id, p_idempotency_key, v_uid
        )
        returning * into v_share_ledger;

        insert into public.cash_ledger (
            direction, category, amount, memo, payment_ref,
            ref_share_ledger_id, idempotency_key, created_by
        )
        values (
            'out', 'share_redemption', v_amount,
            'Trade request redemption ' || v_request.id::text,
            v_payment_ref, v_share_ledger.id, p_idempotency_key, v_uid
        )
        returning * into v_cash_ledger;

        update public.member_holdings
        set
            shares = shares - v_request.shares_requested,
            updated_at = clock_timestamp()
        where member_id = v_request.member_id;

        update public.share_state
        set
            sold_shares = sold_shares - v_request.shares_requested,
            sold_value = sold_value - v_amount,
            pooled_cash = pooled_cash - v_amount
        where id = 1;
        v_event_type := 'share.redeemed';
        v_action := 'share.request_sell_approved';
    end if;

    perform public.write_outbox(
        'cash.posted',
        jsonb_build_object(
            'cash_ledger_id', v_cash_ledger.id,
            'direction', v_cash_ledger.direction,
            'category', v_cash_ledger.category,
            'amount', public.format_money(v_cash_ledger.amount),
            'payment_ref', v_cash_ledger.payment_ref,
            'share_ledger_id', v_share_ledger.id,
            'request_id', v_request.id,
            'posted_at', public.iso_utc(v_cash_ledger.created_at)
        )
    );

    update public.share_requests
    set
        status = 'completed'::public.request_status,
        approved_price = v_price,
        approved_amount = v_amount,
        approved_by = v_uid,
        approved_at = clock_timestamp(),
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        completed_at = clock_timestamp(),
        assigned_to = coalesce(assigned_to, v_uid),
        payment_reference = v_payment_ref,
        payment_ref = v_payment_ref,
        cash_received = case when type = 'buy' then v_amount else null end,
        share_ledger_id = v_share_ledger.id,
        cash_ledger_id = v_cash_ledger.id,
        receipt_number = v_receipt
    where id = p_request_id
    returning * into v_request;

    v_new_state := public.apply_state_change(
        v_uid,
        v_action,
        'share_requests',
        v_request.id::text,
        jsonb_build_object(
            'request', v_before_request,
            'state', v_before_state
        ),
        jsonb_build_object(
            'request', to_jsonb(v_request),
            'share_ledger_id', v_share_ledger.id,
            'cash_ledger_id', v_cash_ledger.id
        ),
        v_request.id,
        v_event_type,
        jsonb_build_object(
            'request_id', v_request.id,
            'receipt_number', v_receipt,
            'member_id', v_request.member_id,
            'member_no', v_member.member_no,
            'type', v_request.type,
            'share_ledger_id', v_share_ledger.id,
            'shares', v_request.shares_requested,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount),
            'payment_reference', v_payment_ref,
            'completed_at', public.iso_utc(v_request.completed_at)
        )
    );

    v_body := format(
        'Request completed: %s shares at final price ETB %s = ETB %s. Receipt %s. Payment reference: %s.',
        v_request.shares_requested, public.format_money(v_price),
        public.format_money(v_amount), v_receipt, v_payment_ref
    );
    perform public.add_share_request_system_message(
        v_request.id, v_uid, 'staff', v_body
    );
    perform public.notify_user(
        v_request.member_id,
        'share.request_completed',
        case when v_request.type = 'buy'
            then 'Share purchase completed' else 'Share sale completed' end,
        v_body,
        jsonb_build_object(
            'request_id', v_request.id,
            'type', v_request.type,
            'status', 'completed',
            'receipt_number', v_receipt,
            'shares', v_request.shares_requested,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount)
        )
    );
    perform public.write_outbox(
        'share.request_completed',
        jsonb_build_object(
            'request_id', v_request.id,
            'member_id', v_request.member_id,
            'type', v_request.type,
            'status', 'completed',
            'receipt_number', v_receipt,
            'shares', v_request.shares_requested,
            'price_per_share', public.format_money(v_price),
            'amount', public.format_money(v_amount),
            'version', v_new_state.version
        )
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'request', public.share_trade_request_json(v_request),
        'type', v_request.type,
        'status', 'completed',
        'receipt_number', v_receipt,
        'shares', v_request.shares_requested,
        'price_per_share', public.format_money(v_price),
        'amount', public.format_money(v_amount),
        'payment_reference', v_payment_ref,
        'share_ledger_id', v_share_ledger.id,
        'cash_ledger_id', v_cash_ledger.id,
        'version', v_new_state.version,
        'completed_at', public.iso_utc(v_request.completed_at),
        'member_id', v_request.member_id
    );
    perform public.idempotency_store(
        p_idempotency_key, 'approve_share_request', v_response
    );
    return v_response;
end;
$$;

create or replace function public.approve_share_request(
    p_request_id uuid,
    p_idempotency_key uuid
)
returns jsonb
language sql
security definer
set search_path = public, pg_temp
as $$
    select public.approve_share_request(
        p_request_id, p_idempotency_key, null::text
    );
$$;

-- Internal helpers and role checks.
revoke all on function public.require_share_trade_reviewer()
    from public, anon, authenticated;
revoke all on function public.share_trade_request_json(
    public.share_requests, integer, text, text, text
) from public, anon, authenticated;
revoke all on function public.add_share_request_system_message(
    uuid, uuid, text, text
) from public, anon, authenticated;

-- Public RPC surface.
revoke all on function public.create_share_request(text, bigint, uuid)
    from public, anon;
revoke all on function public.list_my_share_requests(text)
    from public, anon;
revoke all on function public.get_share_request_detail(uuid)
    from public, anon;
revoke all on function public.list_share_request_messages(uuid, boolean)
    from public, anon;
revoke all on function public.send_share_request_message(uuid, text, text)
    from public, anon;
revoke all on function public.cancel_share_request(uuid)
    from public, anon;
revoke all on function public.take_share_request(uuid)
    from public, anon;
revoke all on function public.assign_share_request(uuid, uuid)
    from public, anon;
revoke all on function public.set_share_trade_reviewer(uuid, boolean)
    from public, anon;
revoke all on function public.list_share_trade_reviewers()
    from public, anon;
revoke all on function public.set_share_request_payment_reference(uuid, text)
    from public, anon;
revoke all on function public.confirm_share_request_approval(uuid)
    from public, anon;
revoke all on function public.reject_share_trade_request(uuid, text)
    from public, anon;
revoke all on function public.list_share_trade_requests(text, integer)
    from public, anon;
revoke all on function public.approve_share_request(uuid, uuid, text)
    from public, anon;
revoke all on function public.approve_share_request(uuid, uuid)
    from public, anon;

grant execute on function public.create_share_request(text, bigint, uuid)
    to authenticated, service_role;
grant execute on function public.list_my_share_requests(text)
    to authenticated, service_role;
grant execute on function public.get_share_request_detail(uuid)
    to authenticated, service_role;
grant execute on function public.list_share_request_messages(uuid, boolean)
    to authenticated, service_role;
grant execute on function public.send_share_request_message(uuid, text, text)
    to authenticated, service_role;
grant execute on function public.cancel_share_request(uuid)
    to authenticated, service_role;
grant execute on function public.take_share_request(uuid)
    to authenticated, service_role;
grant execute on function public.assign_share_request(uuid, uuid)
    to authenticated, service_role;
grant execute on function public.set_share_trade_reviewer(uuid, boolean)
    to authenticated, service_role;
grant execute on function public.list_share_trade_reviewers()
    to authenticated, service_role;
grant execute on function public.set_share_request_payment_reference(uuid, text)
    to authenticated, service_role;
grant execute on function public.confirm_share_request_approval(uuid)
    to authenticated, service_role;
grant execute on function public.reject_share_trade_request(uuid, text)
    to authenticated, service_role;
grant execute on function public.list_share_trade_requests(text, integer)
    to authenticated, service_role;
grant execute on function public.approve_share_request(uuid, uuid, text)
    to authenticated, service_role;
grant execute on function public.approve_share_request(uuid, uuid)
    to authenticated, service_role;

-- Helpers referenced by RLS policies.
revoke all on function public.is_share_trade_reviewer(uuid)
    from public, anon;
revoke all on function public.can_access_share_request(uuid, uuid)
    from public, anon;
revoke all on function public.share_request_id_from_path(text)
    from public, anon;
grant execute on function public.is_share_trade_reviewer(uuid)
    to authenticated, service_role;
grant execute on function public.can_access_share_request(uuid, uuid)
    to authenticated, service_role;
grant execute on function public.share_request_id_from_path(text)
    to authenticated, service_role;

commit;
