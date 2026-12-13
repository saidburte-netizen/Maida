-- Maida SACCO · Part 9 of 10: liquidity pool tables, ledger, policy proposal and approval. Needs: core migrations.
-- Safe to re-run.
begin;

create table if not exists public.liquidity_pools (
    id uuid primary key default gen_random_uuid(),
    code text not null unique check (code ~ '^[a-z_]{3,40}$'),
    name text not null,
    purpose text,
    min_pct numeric(5, 2) not null default 0 check (min_pct between 0 and 100),
    target_pct numeric(5, 2) not null default 0 check (target_pct between 0 and 100),
    max_pct numeric(5, 2) not null default 100 check (max_pct between 0 and 100),
    active boolean not null default true,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint pool_pct_order check (min_pct <= max_pct)
);
drop trigger if exists pools_set_updated_at on public.liquidity_pools;
create trigger pools_set_updated_at before update on public.liquidity_pools
for each row execute function public.set_updated_at();

-- Placeholder bounds only. The board decides the real percentages by approving
-- a policy; these seed rows set guard rails and can be changed by migration.
insert into public.liquidity_pools (code, name, purpose, min_pct, target_pct, max_pct) values
    ('operating', 'Operating fund', 'Running costs, salaries, rent', 5, 15, 40),
    ('liquidity_reserve', 'Liquidity reserve', 'Cash kept ready for member redemptions', 20, 30, 70),
    ('financing', 'Interest-free financing', 'Funds available for interest-free member financing', 10, 55, 80)
on conflict (code) do nothing;

create table if not exists public.pool_policies (
    version integer primary key check (version > 0),
    status text not null default 'pending_approval'
        check (status in ('pending_approval', 'active', 'superseded', 'rejected')),
    allocations jsonb not null,
    min_reserve_pct numeric(5, 2) not null check (min_reserve_pct between 0 and 100),
    note text,
    proposed_by uuid not null references auth.users (id),
    proposed_at timestamptz not null default now(),
    approved_by uuid references auth.users (id),
    decided_at timestamptz,
    decision_note text,
    constraint pool_policy_checker check (approved_by is null or approved_by <> proposed_by)
);
create unique index if not exists pool_policy_one_active
    on public.pool_policies (status) where status = 'active';
create unique index if not exists pool_policy_one_pending
    on public.pool_policies (status) where status = 'pending_approval';

create table if not exists public.pool_ledger (
    id bigint generated always as identity primary key,
    pool_id uuid not null references public.liquidity_pools (id),
    amount numeric(18, 2) not null check (amount <> 0),
    kind text not null check (kind in (
        'allocation', 'transfer_in', 'transfer_out', 'disbursement', 'return')),
    memo text,
    transfer_group uuid,
    idempotency_key uuid not null unique,
    created_by uuid references auth.users (id),
    created_at timestamptz not null default now()
);
create index if not exists pool_ledger_pool_idx on public.pool_ledger (pool_id, id);

drop trigger if exists pool_ledger_block_update on public.pool_ledger;
create trigger pool_ledger_block_update before update on public.pool_ledger
for each row execute function public.block_ledger_mutation();
drop trigger if exists pool_ledger_block_delete on public.pool_ledger;
create trigger pool_ledger_block_delete before delete on public.pool_ledger
for each row execute function public.block_ledger_mutation();

-- Internal: total allocated across pools.
create or replace function public.pool_allocated_total()
returns numeric
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select coalesce(sum(amount), 0)::numeric(18, 2) from public.pool_ledger;
$$;

create or replace function public.get_pool_overview()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_cash numeric(18, 2);
    v_alloc numeric(18, 2);
    v_policy public.pool_policies;
    v_pools jsonb;
    v_reserve numeric(18, 2);
begin
    perform public.require_staff(array['secretary', 'treasurer', 'board_chair',
        'control_committee', 'admin']::public.app_role[]);
    select s.pooled_cash into v_cash from public.share_state as s where s.id = 1;
    v_alloc := public.pool_allocated_total();
    select * into v_policy from public.pool_policies as p where p.status = 'active';

    select coalesce(jsonb_agg(jsonb_build_object(
        'code', lp.code, 'name', lp.name, 'purpose', lp.purpose,
        'balance', to_char(b.bal, 'FM999999999999990.00'),
        'actual_pct', case when v_cash > 0
            then round(b.bal * 100 / v_cash, 2) else 0 end,
        'target_pct', coalesce((v_policy.allocations ->> lp.code)::numeric, 0),
        'min_pct', lp.min_pct, 'max_pct', lp.max_pct) order by lp.code), '[]'::jsonb)
    into v_pools
    from public.liquidity_pools as lp
    cross join lateral (
        select coalesce(sum(l.amount), 0)::numeric(18, 2) as bal
        from public.pool_ledger as l where l.pool_id = lp.id) as b
    where lp.active;

    select coalesce(sum(l.amount), 0) into v_reserve
    from public.pool_ledger as l
    join public.liquidity_pools as lp on lp.id = l.pool_id
    where lp.code = 'liquidity_reserve';

    return jsonb_build_object(
        'pooled_cash', to_char(v_cash, 'FM999999999999990.00'),
        'allocated', to_char(v_alloc, 'FM999999999999990.00'),
        'unallocated', to_char(v_cash - v_alloc, 'FM999999999999990.00'),
        'policy_version', v_policy.version,
        'min_reserve_pct', v_policy.min_reserve_pct,
        'reserve_ok', case when v_policy.version is null then null
            else v_reserve >= round(v_cash * v_policy.min_reserve_pct / 100, 2) end,
        'pools', v_pools);
end;
$$;

create or replace function public.list_pool_policies()
returns setof public.pool_policies
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(array['secretary', 'treasurer', 'board_chair',
        'control_committee', 'admin']::public.app_role[]);
    return query select * from public.pool_policies as p order by p.version desc;
end;
$$;

create or replace function public.propose_pool_policy(
    p_allocations jsonb, p_min_reserve_pct numeric, p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['treasurer', 'board_chair', 'admin']::public.app_role[]);
    v_pool record;
    v_sum numeric := 0;
    v_pct numeric;
    v_keys integer;
    v_active integer;
    v_version integer;
begin
    if p_allocations is null or jsonb_typeof(p_allocations) <> 'object' then
        raise exception 'validation_failed: allocations must be an object of pool code to percent';
    end if;
    if p_min_reserve_pct is null or p_min_reserve_pct < 0 or p_min_reserve_pct > 100 then
        raise exception 'validation_failed: reserve percent must be between 0 and 100';
    end if;
    select count(*) into v_keys from jsonb_object_keys(p_allocations);
    select count(*) into v_active from public.liquidity_pools where active;
    if v_keys <> v_active then
        raise exception 'validation_failed: give a percent for every active pool';
    end if;

    for v_pool in select * from public.liquidity_pools where active loop
        if not (p_allocations ? v_pool.code) then
            raise exception 'validation_failed: missing pool %', v_pool.code;
        end if;
        begin
            v_pct := (p_allocations ->> v_pool.code)::numeric;
        exception when others then
            raise exception 'validation_failed: % is not a number', v_pool.code;
        end;
        if v_pct < v_pool.min_pct or v_pct > v_pool.max_pct then
            raise exception 'validation_failed: % must be between % and %',
                v_pool.code, v_pool.min_pct, v_pool.max_pct;
        end if;
        v_sum := v_sum + v_pct;
        if v_pool.code = 'liquidity_reserve' and v_pct < p_min_reserve_pct then
            raise exception 'validation_failed: liquidity_reserve target is below the minimum reserve';
        end if;
    end loop;
    if round(v_sum, 2) <> 100.00 then
        raise exception 'validation_failed: percentages must add up to 100 (now %)', v_sum;
    end if;
    if exists (select 1 from public.pool_policies where status = 'pending_approval') then
        raise exception 'validation_failed: another policy is already waiting for approval';
    end if;

    select coalesce(max(version), 0) + 1 into v_version from public.pool_policies;
    insert into public.pool_policies (version, allocations, min_reserve_pct, note, proposed_by)
    values (v_version, p_allocations, p_min_reserve_pct, p_note, v_uid);

    perform public.write_audit(v_uid, 'pool_policy.proposed', 'pool_policies',
        v_version::text, null, p_allocations, null);
    return jsonb_build_object('version', v_version, 'status', 'pending_approval');
end;
$$;

create or replace function public.decide_pool_policy(
    p_version integer, p_decision text, p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['board_chair', 'admin']::public.app_role[]);
    v_pol public.pool_policies;
    v_code text;
begin
    if p_decision not in ('approve', 'reject') then
        raise exception 'validation_failed: decision must be approve or reject';
    end if;
    select * into v_pol from public.pool_policies as p where p.version = p_version for update;
    if not found then
        raise exception 'validation_failed: policy not found';
    end if;
    if v_pol.status <> 'pending_approval' then
        raise exception 'validation_failed: policy is already %', v_pol.status;
    end if;
    if v_pol.proposed_by = v_uid then
        raise exception 'forbidden: the proposer cannot approve their own policy';
    end if;

    if p_decision = 'reject' then
        update public.pool_policies
        set status = 'rejected', approved_by = null, decided_at = clock_timestamp(),
            decision_note = p_note
        where version = p_version;
    else
        update public.pool_policies set status = 'superseded' where status = 'active';
        update public.pool_policies
        set status = 'active', approved_by = v_uid, decided_at = clock_timestamp(),
            decision_note = p_note
        where version = p_version;
        for v_code in select jsonb_object_keys(v_pol.allocations) loop
            update public.liquidity_pools
            set target_pct = (v_pol.allocations ->> v_code)::numeric
            where code = v_code;
        end loop;
    end if;

    perform public.write_audit(v_uid, 'pool_policy.' || p_decision, 'pool_policies',
        p_version::text, null, jsonb_build_object('note', p_note), null);
    return jsonb_build_object('version', p_version,
        'status', case when p_decision = 'approve' then 'active' else 'rejected' end);
end;
$$;

alter table public.liquidity_pools enable row level security;
alter table public.pool_policies enable row level security;
alter table public.pool_ledger enable row level security;
revoke all on public.liquidity_pools, public.pool_policies,
    public.pool_ledger from anon, authenticated;

revoke all on function public.pool_allocated_total() from public, anon, authenticated;
grant execute on function public.pool_allocated_total() to service_role;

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
              'get_pool_overview',
              'list_pool_policies',
              'propose_pool_policy',
              'decide_pool_policy'])
    loop
        execute format('revoke all on function %s from public, anon, authenticated', r.sig);
        execute format('grant execute on function %s to authenticated, service_role', r.sig);
    end loop;
end
$$;

commit;
