-- Maida SACCO · Part 10 of 10: allocate, transfer, disbursement gate, balance check. Needs: part 9.
-- Safe to re-run.
begin;

create or replace function public.allocate_to_pool(
    p_pool_code text, p_amount numeric, p_memo text, p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['treasurer', 'admin']::public.app_role[]);
    v_pool public.liquidity_pools;
    v_cash numeric(18, 2);
    v_existing public.pool_ledger;
    v_id bigint;
begin
    if p_idempotency_key is null then
        raise exception 'validation_failed: idempotency key is required';
    end if;
    if p_amount is null or p_amount <= 0 or p_amount <> round(p_amount, 2) then
        raise exception 'validation_failed: amount must be positive with at most 2 decimals';
    end if;
    perform pg_advisory_xact_lock(hashtext('maida.pool_ledger'));

    select * into v_existing from public.pool_ledger where idempotency_key = p_idempotency_key;
    if found then
        return jsonb_build_object('ledger_id', v_existing.id, 'replayed', true);
    end if;
    if not exists (select 1 from public.pool_policies where status = 'active') then
        raise exception 'validation_failed: no approved pool policy yet';
    end if;
    select * into v_pool from public.liquidity_pools where code = p_pool_code and active;
    if not found then
        raise exception 'validation_failed: unknown pool';
    end if;
    select s.pooled_cash into v_cash from public.share_state as s where s.id = 1;
    if p_amount > v_cash - public.pool_allocated_total() then
        raise exception 'insufficient_cash: only % is unallocated',
            (v_cash - public.pool_allocated_total());
    end if;

    insert into public.pool_ledger (pool_id, amount, kind, memo, idempotency_key, created_by)
    values (v_pool.id, p_amount, 'allocation', p_memo, p_idempotency_key, v_uid)
    returning id into v_id;
    perform public.write_audit(v_uid, 'pool.allocated', 'pool_ledger', v_id::text, null,
        jsonb_build_object('pool', p_pool_code, 'amount', p_amount), null);
    return jsonb_build_object('ledger_id', v_id, 'replayed', false);
end;
$$;

create or replace function public.can_disburse(p_pool_code text, p_amount numeric)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_pool public.liquidity_pools;
    v_bal numeric(18, 2);
    v_cash numeric(18, 2);
    v_pol public.pool_policies;
    v_reserve numeric(18, 2);
    v_reserve_after numeric(18, 2);
    v_required numeric(18, 2);
begin
    perform public.require_staff(array['treasurer', 'board_chair', 'admin']::public.app_role[]);
    if p_amount is null or p_amount <= 0 then
        return jsonb_build_object('ok', false, 'reason', 'amount must be positive');
    end if;
    select * into v_pol from public.pool_policies where status = 'active';
    if not found then
        return jsonb_build_object('ok', false, 'reason', 'no approved pool policy');
    end if;
    select * into v_pool from public.liquidity_pools where code = p_pool_code and active;
    if not found then
        return jsonb_build_object('ok', false, 'reason', 'unknown pool');
    end if;
    select coalesce(sum(amount), 0) into v_bal from public.pool_ledger where pool_id = v_pool.id;
    select s.pooled_cash into v_cash from public.share_state as s where s.id = 1;
    select coalesce(sum(l.amount), 0) into v_reserve
    from public.pool_ledger as l join public.liquidity_pools as lp on lp.id = l.pool_id
    where lp.code = 'liquidity_reserve';

    if p_amount > v_bal then
        return jsonb_build_object('ok', false, 'reason', 'pool balance too low',
            'pool_balance', v_bal);
    end if;
    v_reserve_after := v_reserve - case when p_pool_code = 'liquidity_reserve' then p_amount else 0 end;
    v_required := round((v_cash - p_amount) * v_pol.min_reserve_pct / 100, 2);
    if v_reserve_after < v_required then
        return jsonb_build_object('ok', false, 'reason', 'would breach minimum liquidity reserve',
            'reserve_after', v_reserve_after, 'required', v_required);
    end if;
    return jsonb_build_object('ok', true, 'pool_balance', v_bal,
        'reserve_after', v_reserve_after, 'required', v_required);
end;
$$;

create or replace function public.transfer_between_pools(
    p_from_code text, p_to_code text, p_amount numeric, p_memo text,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['treasurer', 'admin']::public.app_role[]);
    v_from public.liquidity_pools;
    v_to public.liquidity_pools;
    v_bal numeric(18, 2);
    v_group uuid := p_idempotency_key;
    v_key_in uuid;
    v_reserve numeric(18, 2);
    v_cash numeric(18, 2);
    v_pol public.pool_policies;
begin
    if p_idempotency_key is null then
        raise exception 'validation_failed: idempotency key is required';
    end if;
    if p_amount is null or p_amount <= 0 or p_amount <> round(p_amount, 2) then
        raise exception 'validation_failed: amount must be positive with at most 2 decimals';
    end if;
    if p_from_code = p_to_code then
        raise exception 'validation_failed: choose two different pools';
    end if;
    perform pg_advisory_xact_lock(hashtext('maida.pool_ledger'));

    if exists (select 1 from public.pool_ledger where idempotency_key = p_idempotency_key) then
        return jsonb_build_object('transfer_group', v_group, 'replayed', true);
    end if;
    select * into v_pol from public.pool_policies where status = 'active';
    if not found then
        raise exception 'validation_failed: no approved pool policy yet';
    end if;
    select * into v_from from public.liquidity_pools where code = p_from_code and active;
    select * into v_to from public.liquidity_pools where code = p_to_code and active;
    if v_from.id is null or v_to.id is null then
        raise exception 'validation_failed: unknown pool';
    end if;
    select coalesce(sum(amount), 0) into v_bal from public.pool_ledger where pool_id = v_from.id;
    if p_amount > v_bal then
        raise exception 'insufficient_cash: source pool balance is %', v_bal;
    end if;
    if p_from_code = 'liquidity_reserve' then
        select s.pooled_cash into v_cash from public.share_state as s where s.id = 1;
        select coalesce(sum(amount), 0) into v_reserve from public.pool_ledger where pool_id = v_from.id;
        if v_reserve - p_amount < round(v_cash * v_pol.min_reserve_pct / 100, 2) then
            raise exception 'validation_failed: transfer would breach the minimum liquidity reserve';
        end if;
    end if;

    v_key_in := md5(p_idempotency_key::text || ':in')::uuid;
    insert into public.pool_ledger (pool_id, amount, kind, memo, transfer_group, idempotency_key, created_by)
    values (v_from.id, -p_amount, 'transfer_out', p_memo, v_group, p_idempotency_key, v_uid),
           (v_to.id, p_amount, 'transfer_in', p_memo, v_group, v_key_in, v_uid);
    perform public.write_audit(v_uid, 'pool.transferred', 'pool_ledger', v_group::text, null,
        jsonb_build_object('from', p_from_code, 'to', p_to_code, 'amount', p_amount), null);
    return jsonb_build_object('transfer_group', v_group, 'replayed', false);
end;
$$;

create or replace function public.check_pool_balances()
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
    perform public.require_staff(array['secretary', 'treasurer', 'board_chair',
        'control_committee', 'admin']::public.app_role[]);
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
              'allocate_to_pool',
              'can_disburse',
              'transfer_between_pools',
              'check_pool_balances'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

commit;
