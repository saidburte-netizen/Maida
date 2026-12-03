begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Oversell and unverified member.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select throws_like(
    $$select public.request_share_purchase(100001, 'b0000000-0000-0000-0000-000000000001'::uuid)$$,
    'insufficient_remaining_shares%',
    'oversell request is rejected'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true);

select throws_like(
    $$select public.request_share_purchase(1, 'b0000000-0000-0000-0000-000000000002'::uuid)$$,
    'not_verified%',
    'unverified member cannot request shares'
);

reset role;

-- Wrong role.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select throws_like(
    $$select public.confirm_share_purchase(
        gen_random_uuid(), 100.00, 'X', 'b0000000-0000-0000-0000-000000000003'::uuid
    )$$,
    'forbidden%',
    'ordinary member cannot confirm purchases'
);

reset role;

-- Control committee is read-only.
set local role authenticated;
select set_config('request.jwt.claim.sub', '55555555-5555-5555-5555-555555555555', true);

select throws_like(
    $$select public.request_share_purchase(1, 'b0000000-0000-0000-0000-000000000004'::uuid)$$,
    'forbidden%',
    'control committee cannot write as a member'
);

reset role;

-- Create a valid purchase and confirm it.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    public.request_share_purchase(10, 'b0000000-0000-0000-0000-000000000005'::uuid) ->> 'status',
    'pending',
    'valid purchase request succeeds'
);

select is(
    public.request_share_purchase(10, 'b0000000-0000-0000-0000-000000000005'::uuid),
    public.request_share_purchase(10, 'b0000000-0000-0000-0000-000000000005'::uuid),
    'replaying a request idempotency key returns the original payload'
);

reset role;

select is(
    (
        select count(*)::integer from public.share_requests
        where idempotency_key = 'b0000000-0000-0000-0000-000000000005'
    ),
    1,
    'idempotent request created exactly one row'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

select is(
    public.confirm_share_purchase(
        (
            select id from public.share_requests
            where idempotency_key = 'b0000000-0000-0000-0000-000000000005'
        ),
        1000.00,
        'BANK-REF-2',
        'b0000000-0000-0000-0000-000000000006'::uuid
    ) ->> 'status',
    'confirmed',
    'valid confirmation succeeds'
);

select is(
    public.confirm_share_purchase(
        (
            select id from public.share_requests
            where idempotency_key = 'b0000000-0000-0000-0000-000000000005'
        ),
        1000.00,
        'BANK-REF-2',
        'b0000000-0000-0000-0000-000000000006'::uuid
    ) ->> 'status',
    'confirmed',
    'replaying a confirmation idempotency key returns the original payload'
);

reset role;

select is(
    (select sold_shares from public.share_state where id = 1),
    10::bigint,
    'idempotent replay did not issue shares twice'
);

-- A key cannot be reused for a different operation.
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);

select throws_like(
    $$select public.post_cash_entry(
        'income', 'in', 10, 'Cross-op key',
        'b0000000-0000-0000-0000-000000000005'::uuid
    )$$,
    'validation_failed%',
    'an idempotency key is bound to one operation'
);

-- Negative cash guard.
select throws_like(
    $$select public.post_cash_entry(
        'expense', 'out', 5000, 'Too much',
        'b0000000-0000-0000-0000-000000000007'::uuid
    )$$,
    'insufficient_cash%',
    'cash outflow cannot make pooled cash negative'
);

-- Redemption cannot exceed holdings.
select throws_like(
    $$select public.redeem_shares(
        '11111111-1111-1111-1111-111111111111', 11,
        'b0000000-0000-0000-0000-000000000008'::uuid
    )$$,
    'validation_failed%',
    'redemption cannot exceed member holdings'
);

reset role;

-- Maker cannot approve their own request.
set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);

select is(
    public.set_offer_price(105.00, 'Test self approval') ->> 'status',
    'pending',
    'chair can request a price change'
);

select throws_ok(
    $$select public.approve_pending(
        (select id from public.approvals
         where kind = 'offer_price' and status = 'pending')
    )$$,
    'P0001',
    'forbidden: a user can never approve their own request',
    'self approval is rejected'
);

reset role;

-- Non-approver cannot approve.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select throws_like(
    $$select public.approve_pending(
        (select id from public.approvals
         where kind = 'offer_price' and status = 'pending')
    )$$,
    'forbidden%',
    'ordinary member cannot approve'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    (select count(*)::integer from public.check_balances()),
    0,
    'rejections leave the ledger consistent'
);
reset role;

select * from finish();
rollback;
