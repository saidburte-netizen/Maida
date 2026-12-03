begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- ---------------------------------------------------------------------------
-- Purchase request -> staff confirmation -> ledgers, holdings and state
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    public.request_share_purchase(
        10, 'a0000000-0000-0000-0000-000000000001'::uuid
    ) ->> 'status',
    'pending',
    'verified member can request a share purchase'
);

reset role;

select is(
    (
        select count(*)::integer
        from public.share_requests
        where idempotency_key = 'a0000000-0000-0000-0000-000000000001'
    ),
    1,
    'purchase request is persisted once'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

select is(
    public.confirm_share_purchase(
        (
            select id from public.share_requests
            where idempotency_key = 'a0000000-0000-0000-0000-000000000001'
        ),
        1000.00,
        'BANK-REF-1',
        'a0000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'status',
    'confirmed',
    'secretary can confirm a fully paid purchase'
);

reset role;

select is(
    (select sold_shares from public.share_state where id = 1),
    10::bigint,
    'sold shares increased by the issue'
);
select is(
    (select shares from public.member_holdings
     where member_id = '11111111-1111-1111-1111-111111111111'),
    10::bigint,
    'member holdings increased by the issue'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    1000.00::numeric,
    'pooled cash increased by the cash received'
);
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    (select count(*)::integer from public.check_balances()),
    0,
    'invariants hold after purchase'
);
reset role;

-- ---------------------------------------------------------------------------
-- Redemption with maker-checker approval
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);

select is(
    public.redeem_shares(
        '11111111-1111-1111-1111-111111111111',
        2,
        'a0000000-0000-0000-0000-000000000003'::uuid
    ) ->> 'status',
    'pending',
    'redemption creates a pending approval'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);

select is(
    public.approve_pending(
        (
            select id from public.approvals
            where kind = 'share_redemption' and status = 'pending'
        )
    ) ->> 'status',
    'approved',
    'board chair can approve a redemption'
);

reset role;

select is(
    (select sold_shares from public.share_state where id = 1),
    8::bigint,
    'redemption reduced sold shares'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    800.00::numeric,
    'redemption paid cash out'
);
select is(
    (select count(*)::integer from public.check_balances()),
    0,
    'invariants hold after redemption'
);

-- ---------------------------------------------------------------------------
-- Offer price and authorized shares require a second approver
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);

select is(
    public.set_offer_price(110.00, 'Annual board review') ->> 'status',
    'pending',
    'price change is queued for approval'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);

select is(
    public.approve_pending(
        (
            select id from public.approvals
            where kind = 'offer_price' and status = 'pending'
        )
    ) ->> 'status',
    'approved',
    'admin can approve a price change made by the chair'
);

select is(
    public.increase_authorized_shares(5000, 'Member growth') ->> 'status',
    'pending',
    'authorized share increase is queued for approval'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);

select is(
    public.approve_pending(
        (
            select id from public.approvals
            where kind = 'authorized_shares' and status = 'pending'
        )
    ) ->> 'status',
    'approved',
    'chair can approve an increase requested by admin'
);

reset role;

select is(
    (select offer_price from public.share_state where id = 1),
    110.00::numeric,
    'offer price was applied'
);
select is(
    (select authorized_shares from public.share_state where id = 1),
    105000::bigint,
    'authorized shares were increased'
);

-- ---------------------------------------------------------------------------
-- Threshold cash outflow, valuation adjustment, read models
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);

select is(
    public.post_cash_entry(
        'income', 'in', 50000, 'Member deposits',
        'a0000000-0000-0000-0000-000000000004'::uuid
    ) ->> 'status',
    'posted',
    'cash inflow posts immediately'
);

select is(
    public.post_cash_entry(
        'expense', 'out', 20000, 'Rent',
        'a0000000-0000-0000-0000-000000000005'::uuid
    ) ->> 'status',
    'pending_approval',
    'cash outflow above threshold is queued'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);

select is(
    public.approve_pending(
        (
            select id from public.approvals
            where kind = 'cash_outflow' and status = 'pending'
        )
    ) ->> 'status',
    'approved',
    'chair approves the large outflow'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);

select is(
    public.post_valuation_adjustment(1000.00, 'Equipment revaluation') ->> 'status',
    'pending',
    'valuation adjustment is queued'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);

select is(
    public.approve_pending(
        (
            select id from public.approvals
            where kind = 'valuation_adjustment' and status = 'pending'
        )
    ) ->> 'status',
    'approved',
    'chair approves the valuation adjustment'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    (public.get_my_holdings() ->> 'shares')::bigint,
    8::bigint,
    'member holdings read model matches'
);
select ok(
    jsonb_array_length(public.list_my_transactions(50, null) -> 'items') >= 4,
    'member transaction feed includes share and cash entries'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    (select count(*)::integer from public.check_balances()),
    0,
    'all invariants hold after the full happy path'
);
reset role;
select is(
    (select net_other_assets from public.share_state where id = 1),
    1000.00::numeric,
    'net other assets reflects the approved valuation change'
);

select * from finish();
rollback;
