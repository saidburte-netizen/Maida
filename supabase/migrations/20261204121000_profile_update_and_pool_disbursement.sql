-- Maida SACCO: profile self-service, pool disbursement maker-checker, smoke check.
-- Safe to re-run. Errors keep the contract prefixes:
-- validation_failed / insufficient_cash / forbidden / approval_required.

begin;

-- Members may correct their own contact/profile fields, but never their
-- identity number, phone, status, roles or share balances.
create or replace function public.update_my_profile(
    p_full_name text,
    p_email text default null,
    p_town text default null,
    p_occupation text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := auth.uid();
    v_before public.members;
    v_after public.members;
begin
    if v_uid is null then
        raise exception 'forbidden: authentication required';
    end if;
    if p_full_name is null or length(btrim(p_full_name)) < 2
        or length(btrim(p_full_name)) > 120 then
        raise exception 'validation_failed: full name must be 2 to 120 characters';
    end if;
    if p_email is not null and btrim(p_email) <> ''
        and btrim(p_email) !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
        raise exception 'validation_failed: email is invalid';
    end if;
    if length(coalesce(btrim(p_town), '')) > 120
        or length(coalesce(btrim(p_occupation), '')) > 120 then
        raise exception 'validation_failed: town or occupation is too long';
    end if;

    select * into v_before from public.members where id = v_uid for update;
    if not found then
        raise exception 'not_verified: member profile was not found';
    end if;
    if v_before.status = 'suspended' then
        raise exception 'forbidden: suspended accounts cannot edit their profile';
    end if;

    update public.members
    set
        full_name = btrim(p_full_name),
        email = nullif(btrim(p_email), ''),
        town = nullif(btrim(p_town), ''),
        occupation = nullif(btrim(p_occupation), '')
    where id = v_uid
    returning * into v_after;

    perform public.write_audit(
        v_uid,
        'member.profile_updated',
        'members',
        v_uid::text,
        to_jsonb(v_before),
        to_jsonb(v_after),
        null
    );

    return jsonb_build_object(
        'id', v_after.id,
        'member_no', v_after.member_no,
        'full_name', v_after.full_name,
        'email', v_after.email,
        'town', v_after.town,
        'occupation', v_after.occupation,
        'status', v_after.status::text,
        'updated_at', public.iso_utc(v_after.updated_at)
    );
end;
$$;

-- A disbursement request is a cash_outflow approval that also carries a pool
-- code. The approval remains maker-checker: the proposer can never approve it.
create or replace function public.record_pool_disbursement(
    p_pool_code text,
    p_amount numeric,
    p_memo text,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['treasurer', 'admin']::public.app_role[]
    );
    v_pool public.liquidity_pools;
    v_existing public.approvals;
    v_check jsonb;
    v_approval public.approvals;
begin
    if p_idempotency_key is null then
        raise exception 'validation_failed: idempotency key is required';
    end if;
    if p_amount is null or p_amount <= 0 or p_amount <> round(p_amount, 2) then
        raise exception 'validation_failed: amount must be positive with at most 2 decimals';
    end if;
    if nullif(btrim(p_memo), '') is null then
        raise exception 'validation_failed: memo is required';
    end if;

    select * into v_pool
    from public.liquidity_pools
    where code = p_pool_code and active;
    if not found then
        raise exception 'validation_failed: unknown pool';
    end if;

    -- Idempotent replay: same key returns the same pending approval.
    select * into v_existing
    from public.approvals as a
    where a.kind = 'cash_outflow'
      and a.payload ->> 'idempotency_key' = p_idempotency_key::text
    limit 1;
    if found then
        return jsonb_build_object(
            'approval_id', v_existing.id,
            'status', v_existing.status,
            'kind', v_existing.kind,
            'pool_code', v_existing.payload ->> 'pool_code',
            'amount', v_existing.payload ->> 'amount',
            'replayed', true
        );
    end if;

    v_check := public.can_disburse(p_pool_code, p_amount);
    if not coalesce((v_check ->> 'ok')::boolean, false) then
        if (v_check ->> 'reason') = 'pool balance too low' then
            raise exception 'insufficient_cash: pool balance is %', v_check ->> 'pool_balance';
        end if;
        raise exception 'insufficient_cash: %', coalesce(v_check ->> 'reason', 'disbursement blocked');
    end if;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        payload,
        threshold_reason
    )
    values (
        'cash_outflow',
        'pending',
        v_uid,
        jsonb_build_object(
            'amount', public.format_money(p_amount),
            'category', 'expense',
            'memo', btrim(p_memo),
            'pool_code', p_pool_code,
            'idempotency_key', p_idempotency_key::text
        ),
        'Pool disbursements require a second board or admin approval.'
    )
    returning * into v_approval;

    perform public.write_audit(
        v_uid,
        'pool.disbursement_requested',
        'approvals',
        v_approval.id::text,
        null,
        to_jsonb(v_approval),
        v_approval.id
    );

    return jsonb_build_object(
        'approval_id', v_approval.id,
        'status', v_approval.status,
        'kind', v_approval.kind,
        'pool_code', p_pool_code,
        'amount', public.format_money(p_amount),
        'replayed', false
    );
end;
$$;

-- When the approval is applied, approve_pending inserts the cash_ledger row.
-- This trigger atomically writes the matching negative pool_ledger row and
-- re-checks the balance and liquidity reserve at approval time.
create or replace function public.apply_pool_disbursement_to_ledger()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_approval public.approvals;
    v_pool public.liquidity_pools;
    v_policy public.pool_policies;
    v_balance numeric(18, 2);
    v_cash numeric(18, 2);
    v_reserve numeric(18, 2);
    v_reserve_after numeric(18, 2);
    v_required numeric(18, 2);
begin
    if new.direction <> 'out' or new.idempotency_key is null then
        return new;
    end if;

    select * into v_approval
    from public.approvals as a
    where a.id = new.idempotency_key
      and a.kind = 'cash_outflow'
      and a.payload ? 'pool_code';
    if not found then
        return new;
    end if;

    perform pg_advisory_xact_lock(hashtext('maida.pool_ledger'));

    select * into v_pool
    from public.liquidity_pools
    where code = v_approval.payload ->> 'pool_code' and active;
    if not found then
        raise exception 'validation_failed: unknown pool';
    end if;

    select coalesce(sum(amount), 0) into v_balance
    from public.pool_ledger
    where pool_id = v_pool.id;
    if new.amount > v_balance then
        raise exception 'insufficient_cash: pool balance is %', v_balance;
    end if;

    select * into v_policy from public.pool_policies where status = 'active';
    if not found then
        raise exception 'validation_failed: no approved pool policy';
    end if;
    select s.pooled_cash into v_cash from public.share_state as s where s.id = 1;
    select coalesce(sum(l.amount), 0) into v_reserve
    from public.pool_ledger as l
    join public.liquidity_pools as lp on lp.id = l.pool_id
    where lp.code = 'liquidity_reserve';
    v_reserve_after := v_reserve
        - case when v_pool.code = 'liquidity_reserve' then new.amount else 0 end;
    v_required := round((v_cash - new.amount) * v_policy.min_reserve_pct / 100, 2);
    if v_reserve_after < v_required then
        raise exception 'insufficient_cash: disbursement would breach the minimum liquidity reserve';
    end if;

    insert into public.pool_ledger (
        pool_id,
        amount,
        kind,
        memo,
        transfer_group,
        idempotency_key,
        created_by
    )
    values (
        v_pool.id,
        -new.amount,
        'disbursement',
        new.memo,
        v_approval.id,
        md5(new.idempotency_key::text || ':pool')::uuid,
        new.created_by
    );

    perform public.write_audit(
        new.created_by,
        'pool.disbursed',
        'pool_ledger',
        v_approval.id::text,
        null,
        jsonb_build_object(
            'pool', v_pool.code,
            'amount', public.format_money(new.amount),
            'cash_ledger_id', new.id
        ),
        v_approval.id
    );
    return new;
end;
$$;

drop trigger if exists cash_ledger_pool_disbursement on public.cash_ledger;
create trigger cash_ledger_pool_disbursement
before insert on public.cash_ledger
for each row execute function public.apply_pool_disbursement_to_ledger();

-- Internal pool invariant check (safe for service-role smoke checks).
create or replace function public.check_pool_balances_internal()
returns table (problem text, detail text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_cash numeric(18, 2);
    v_alloc numeric(18, 2);
begin
    select s.pooled_cash into v_cash from public.share_state as s where s.id = 1;
    v_alloc := public.pool_allocated_total();

    return query
    select 'negative_pool_balance'::text, lp.code
    from public.liquidity_pools as lp
    where (select coalesce(sum(l.amount), 0) from public.pool_ledger as l where l.pool_id = lp.id) < 0;

    if v_alloc > v_cash then
        return query select 'over_allocated'::text,
            'allocated ' || v_alloc || ' > pooled cash ' || v_cash;
    end if;
    if v_alloc <> 0 and not exists (select 1 from public.pool_policies where status = 'active') then
        return query select 'allocation_without_policy'::text, 'no active policy'::text;
    end if;

    return query
    select 'pool_disbursement_without_cash'::text, l.id::text
    from public.pool_ledger as l
    where l.kind = 'disbursement'
      and not exists (
          select 1 from public.cash_ledger as c
          where c.idempotency_key = l.transfer_group
      );
end;
$$;

create or replace function public.check_pool_balances()
returns table (problem text, detail text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(array['secretary', 'treasurer', 'board_chair',
        'control_committee', 'admin']::public.app_role[]);
    return query select * from public.check_pool_balances_internal();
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
        jsonb_agg(f order by f ->> 'check_code'),
        '[]'::jsonb
    )
    into v_failures
    from (
        select jsonb_build_object(
            'check_code', c.check_code,
            'expected', c.expected,
            'actual', c.actual
        ) as f
        from public.check_balances_internal() as c
        union all
        select jsonb_build_object(
            'check_code', p.problem,
            'expected', 'no problem',
            'actual', coalesce(p.detail, '')
        ) as f
        from public.check_pool_balances_internal() as p
    ) as checks;

    return jsonb_build_object(
        'healthy', jsonb_array_length(v_failures) = 0,
        'failures', v_failures
    );
end;
$$;

revoke all on function public.check_pool_balances_internal() from public, anon, authenticated;
revoke all on function public.update_my_profile(text, text, text, text) from public, anon;
revoke all on function public.record_pool_disbursement(text, numeric, text, uuid) from public, anon;
revoke all on function public.smoke_check() from public, anon, authenticated;

grant execute on function public.update_my_profile(text, text, text, text) to authenticated, service_role;
grant execute on function public.record_pool_disbursement(text, numeric, text, uuid) to authenticated, service_role;
grant execute on function public.check_pool_balances() to authenticated, service_role;
grant execute on function public.smoke_check() to service_role;

commit;
