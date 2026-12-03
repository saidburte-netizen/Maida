-- Maida SACCO: member review, staff-role administration, audit access and the
-- balance invariant checker.
-- Rollback plan: docs/ROLLBACK.md#20261202090900.

begin;

alter table public.members
    add column if not exists review_note text;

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
    if p_decision not in ('verified', 'rejected', 'suspended') then
        raise exception 'validation_failed: decision must be verified, rejected or suspended';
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
            'note', p_note,
            'reviewed_at', public.iso_utc(v_member.reviewed_at)
        )
    );

    v_response := jsonb_build_object(
        'member_id', v_member.id,
        'member_no', v_member.member_no,
        'status', v_member.status,
        'reviewed_at', public.iso_utc(v_member.reviewed_at)
    );
    return v_response;
end;
$$;

create or replace function public.list_member_queue()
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
        array['secretary', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    );

    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'member_id', m.id,
                    'member_no', m.member_no,
                    'full_name', m.full_name,
                    'phone', m.phone,
                    'email', m.email,
                    'town', m.town,
                    'occupation', m.occupation,
                    'referrer_member_no', ref.member_no,
                    'id_photo_path', m.id_photo_path,
                    'status', m.status,
                    'created_at', public.iso_utc(m.created_at),
                    'updated_at', public.iso_utc(m.updated_at)
                )
                order by m.created_at asc
            ),
            '[]'::jsonb
        )
    )
    into v_result
    from public.members as m
    left join public.members as ref on ref.id = m.referrer_member_id
    where m.status = 'pending_review';

    return v_result;
end;
$$;

create or replace function public.list_audit_log(
    p_limit integer default 50,
    p_before_id bigint default null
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
    perform public.require_staff(
        array['board_chair', 'control_committee', 'admin']::public.app_role[]
    );

    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'id', a.id,
                    'actor', a.actor,
                    'action', a.action,
                    'entity', a.entity,
                    'entity_id', a.entity_id,
                    'before', a.before,
                    'after', a.after,
                    'request_id', a.request_id,
                    'created_at', public.iso_utc(a.created_at)
                )
                order by a.id desc
            ),
            '[]'::jsonb
        )
    )
    into v_result
    from (
        select *
        from public.audit_log as l
        where p_before_id is null or l.id < p_before_id
        order by l.id desc
        limit least(greatest(coalesce(p_limit, 50), 1), 200)
    ) as a;

    return v_result;
end;
$$;

create or replace function public.grant_staff_role(
    p_user_id uuid,
    p_role public.app_role
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
begin
    if p_role = 'member' then
        raise exception 'validation_failed: member is implicit and is not a staff role';
    end if;
    if not exists (select 1 from public.members as m where m.id = p_user_id) then
        raise exception 'validation_failed: user is not a registered member';
    end if;

    insert into public.staff_roles (user_id, role, granted_by)
    values (p_user_id, p_role, v_uid)
    on conflict (user_id, role) do nothing;

    perform public.write_audit(
        v_uid,
        'staff.role_granted',
        'staff_roles',
        p_user_id::text,
        null,
        jsonb_build_object('user_id', p_user_id, 'role', p_role),
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'role', p_role,
        'granted', true
    );
end;
$$;

create or replace function public.revoke_staff_role(
    p_user_id uuid,
    p_role public.app_role
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_admin_count integer;
begin
    if p_role = 'admin' and p_user_id = v_uid then
        select count(*) into v_admin_count
        from public.staff_roles as sr
        where sr.role = 'admin';
        if v_admin_count <= 1 then
            raise exception 'validation_failed: cannot remove the last admin';
        end if;
    end if;

    delete from public.staff_roles
    where user_id = p_user_id and role = p_role;

    perform public.write_audit(
        v_uid,
        'staff.role_revoked',
        'staff_roles',
        p_user_id::text,
        jsonb_build_object('user_id', p_user_id, 'role', p_role),
        null,
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'role', p_role,
        'revoked', true
    );
end;
$$;

create or replace function public.check_balances()
returns table (check_code text, expected text, actual text)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    with
    state as (
        select * from public.share_state where id = 1
    ),
    ledger as (
        select
            coalesce(sum(shares), 0)::bigint as shares,
            coalesce(sum(amount), 0)::numeric as sold_value
        from public.share_ledger
    ),
    cash as (
        select coalesce(sum(
            case when direction = 'in' then amount else -amount end
        ), 0)::numeric as pooled_cash
        from public.cash_ledger
    ),
    holdings as (
        select coalesce(sum(shares), 0)::bigint as shares
        from public.member_holdings
    ),
    latest as (
        select * from public.share_snapshots order by version desc limit 1
    )
    select 'sold_shares_matches_ledger'::text, l.shares::text, s.sold_shares::text
    from state as s cross join ledger as l
    where s.sold_shares <> l.shares

    union all

    select 'sold_shares_matches_holdings', h.shares::text, s.sold_shares::text
    from state as s cross join holdings as h
    where s.sold_shares <> h.shares

    union all

    select 'sold_value_matches_ledger', public.format_money(l.sold_value), public.format_money(s.sold_value)
    from state as s cross join ledger as l
    where s.sold_value <> l.sold_value

    union all

    select 'pooled_cash_matches_ledger', public.format_money(c.pooled_cash), public.format_money(s.pooled_cash)
    from state as s cross join cash as c
    where s.pooled_cash <> c.pooled_cash

    union all

    select 'sold_shares_nonnegative', '0', s.sold_shares::text
    from state as s
    where s.sold_shares < 0

    union all

    select 'remaining_shares_nonnegative', '0', (s.authorized_shares - s.sold_shares)::text
    from state as s
    where s.authorized_shares < s.sold_shares

    union all

    select 'authorized_shares_nonnegative', '0', s.authorized_shares::text
    from state as s
    where s.authorized_shares < 0

    union all

    select 'pooled_cash_nonnegative', '0', public.format_money(s.pooled_cash)
    from state as s
    where s.pooled_cash < 0

    union all

    select 'holding_nonnegative', '0', h.shares::text
    from public.member_holdings as h
    where h.shares < 0

    union all

    select
        'current_share_value_matches_policy',
        public.format_money(public.compute_share_value(
            s.pooled_cash, s.net_other_assets, s.sold_shares, s.offer_price
        )),
        public.format_money(s.current_share_value)
    from state as s
    where s.current_share_value <> public.compute_share_value(
        s.pooled_cash, s.net_other_assets, s.sold_shares, s.offer_price
    )

    union all

    select
        'latest_snapshot_matches_state',
        s.version::text,
        coalesce(l.version, 0)::text
    from state as s
    left join latest as l on true
    where
        l.version is null
        or l.version <> s.version
        or l.authorized_shares <> s.authorized_shares
        or l.sold_shares <> s.sold_shares
        or l.remaining_shares <> s.authorized_shares - s.sold_shares
        or l.offer_price <> s.offer_price
        or l.sold_value <> s.sold_value
        or l.remaining_value <> (s.authorized_shares - s.sold_shares) * s.offer_price
        or l.pooled_cash <> s.pooled_cash
        or l.net_other_assets <> s.net_other_assets
        or l.current_share_value <> s.current_share_value
        or l.policy_version <> s.policy_version;
$$;

-- Keep the reconciliation query itself private, and expose it only through a
-- role-checked wrapper. smoke_check is for service-role health probes.
alter function public.check_balances() rename to check_balances_internal;

create or replace function public.check_balances()
returns table (check_code text, expected text, actual text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_balance_reader();
    return query select * from public.check_balances_internal();
end;
$$;

create or replace function public.smoke_check()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_failures jsonb;
begin
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'check_code', c.check_code,
                'expected', c.expected,
                'actual', c.actual
            )
            order by c.check_code
        ),
        '[]'::jsonb
    )
    into v_failures
    from public.check_balances_internal() as c;

    return jsonb_build_object(
        'healthy', jsonb_array_length(v_failures) = 0,
        'failures', v_failures
    );
end;
$$;

revoke all on function public.check_balances_internal() from public, anon, authenticated;
revoke all on function public.smoke_check() from public, anon, authenticated;

grant execute on function public.review_member(uuid, text, text) to authenticated, service_role;
grant execute on function public.list_member_queue() to authenticated, service_role;
grant execute on function public.list_audit_log(integer, bigint) to authenticated, service_role;
grant execute on function public.grant_staff_role(uuid, public.app_role) to authenticated, service_role;
grant execute on function public.revoke_staff_role(uuid, public.app_role) to authenticated, service_role;
grant execute on function public.check_balances() to authenticated, service_role;
grant execute on function public.smoke_check() to service_role;

commit;
