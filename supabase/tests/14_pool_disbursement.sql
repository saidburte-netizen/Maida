begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(11);

-- Seed cash and approve a pool policy.
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);
select public.post_cash_entry(
    'deposit',
    'in',
    100000.00,
    'Seed cash for disbursement test',
    'c0000000-0000-0000-0000-000000000001'::uuid
);
select public.propose_pool_policy(
    '{"operating":10,"liquidity_reserve":30,"financing":60}'::jsonb,
    20,
    'Test policy'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);
select public.decide_pool_policy(1, 'approve', null);
select is(
    (select status from public.list_pool_policies() where version = 1),
    'active',
    'board chair activates the pool policy'
);

-- Allocate enough to operating and the liquidity reserve.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);
select public.allocate_to_pool(
    'operating',
    1000.00,
    'Operating float',
    'c0000000-0000-0000-0000-000000000002'::uuid
);
select public.allocate_to_pool(
    'liquidity_reserve',
    30000.00,
    'Reserve buffer',
    'c0000000-0000-0000-0000-000000000003'::uuid
);

-- Treasurer requests a pool disbursement; it stays maker-checker pending.
select public.record_pool_disbursement(
    'operating',
    100.00,
    'Office supplies',
    'c0000000-0000-0000-0000-000000000004'::uuid
);
select is(
    (
        select status from public.approvals
        where payload ->> 'idempotency_key' = 'c0000000-0000-0000-0000-000000000004'
    ),
    'pending',
    'pool disbursement starts as a pending approval'
);
select is(
    (
        select payload ->> 'pool_code' from public.approvals
        where payload ->> 'idempotency_key' = 'c0000000-0000-0000-0000-000000000004'
    ),
    'operating',
    'approval payload records the source pool'
);

-- Board chair applies the approval; cash and pool ledgers move together.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);
select public.approve_pending((
    select id from public.approvals
    where payload ->> 'idempotency_key' = 'c0000000-0000-0000-0000-000000000004'
));
select is(
    (
        select p ->> 'balance'
        from jsonb_array_elements(public.get_pool_overview() -> 'pools') as p
        where p ->> 'code' = 'operating'
    ),
    '900.00',
    'operating pool balance drops by the disbursement'
);
select is(
    (
        select p ->> 'balance'
        from jsonb_array_elements(public.get_pool_overview() -> 'pools') as p
        where p ->> 'code' = 'liquidity_reserve'
    ),
    '30000.00',
    'liquidity reserve allocation is retained'
);
select is(
    (select count(*)::integer from public.cash_ledger
     where direction = 'out' and amount = 100.00),
    1,
    'approval writes the matching cash outflow'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    99900.00::numeric,
    'pooled cash reflects the disbursement'
);
select is(
    (select count(*)::integer from public.check_pool_balances()),
    0,
    'pool and cash ledgers stay in balance'
);

-- Replaying the same idempotency key must not create a second approval.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);
select is(
    public.record_pool_disbursement(
        'operating',
        100.00,
        'Office supplies',
        'c0000000-0000-0000-0000-000000000004'::uuid
    ) ->> 'replayed',
    'true',
    'replaying a disbursement key returns the original approval'
);
select is(
    (
        select count(*)::integer from public.approvals
        where payload ->> 'idempotency_key' = 'c0000000-0000-0000-0000-000000000004'
    ),
    1,
    'replay does not duplicate the approval'
);

-- Ordinary members cannot request disbursements.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.record_pool_disbursement(
        'operating', 10.00, 'member attempt',
        'c0000000-0000-0000-0000-000000000005'::uuid
    )$$,
    'forbidden%',
    'ordinary member cannot request a disbursement'
);

select * from finish();
rollback;
