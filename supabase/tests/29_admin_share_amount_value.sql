begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Only admins can edit the share amount and total value.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.admin_set_share_amount_and_value(
        2000, 300000, 'member cannot edit',
        '60000000-0000-0000-0000-000000000001'::uuid
    )$$,
    'forbidden%',
    'a non-admin member cannot edit share amount and value'
);

-- Validation happens before any state mutation.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.admin_set_share_amount_and_value(
        0, 300000, 'zero shares',
        '60000000-0000-0000-0000-000000000002'::uuid
    )$$,
    'validation_failed: total shares must be positive%',
    'share amount must be positive'
);
select throws_like(
    $$select public.admin_set_share_amount_and_value(
        2000, 0, 'zero value',
        '60000000-0000-0000-0000-000000000003'::uuid
    )$$,
    'validation_failed: total value must be positive%',
    'value amount must be positive'
);
select throws_like(
    $$select public.admin_set_share_amount_and_value(
        2000, 300000, '   ',
        '60000000-0000-0000-0000-000000000004'::uuid
    )$$,
    'validation_failed: reason is required%',
    'share amount edit requires a reason'
);
select throws_like(
    $$select public.admin_set_share_amount_and_value(
        1000000, 100, 'rounds to zero',
        '60000000-0000-0000-0000-000000000005'::uuid
    )$$,
    'validation_failed: value per share must be at least 0.01%',
    'value per share must round to at least one cent'
);
select throws_like(
    $$select public.admin_set_share_amount_and_value(
        1000000001, 1000000000, 'too many shares',
        '60000000-0000-0000-0000-000000000006'::uuid
    )$$,
    'validation_failed: total shares cannot exceed%',
    'share amount has a safe upper bound'
);

-- With no shares sold, the total value defines the offer price.
select is(
    public.admin_set_share_amount_and_value(
        2000, 300000, 'real opening data',
        '60000000-0000-0000-0000-000000000007'::uuid
    ),
    jsonb_build_object(
        'authorized_shares', 2000,
        'total_value', '300000.00',
        'price', '150.00',
        'previous_authorized_shares', 100000,
        'previous_price', '100.00',
        'previous_total_value', '10000000.00',
        'method', 'offer_price',
        'net_other_assets', '0.00',
        'sold_shares', 0
    ),
    'admin edit returns the new share amount, total value and price'
);
select is(
    (select authorized_shares from public.share_state
    where id = 1),
    2000::bigint,
    'authorized shares are replaced with the real share amount'
);
select is(
    (select offer_price from public.share_state
    where id = 1),
    150.00::numeric,
    'offer price follows total value divided by total shares'
);
select is(
    (select current_share_value from public.share_state
    where id = 1),
    150.00::numeric,
    'current share value follows the new offer price'
);
select is(
    (select count(*) from public.check_balances()),
    0::bigint,
    'state, snapshot and ledger invariants still pass after the edit'
);
select is(
    (select count(*) from public.approvals
     where kind = 'valuation_adjustment' and reason = 'real opening data'),
    1::bigint,
    'admin edit records an approval history entry'
);
select is(
    (
        select count(*)
        from public.audit_log
        where action = 'share_amounts.admin_set'
    ),
    1::bigint,
    'admin edit writes an audit entry'
);
-- outbox_events is service-role/postgres only (no authenticated grant).
reset role;
select is(
    (
        select count(*)
        from public.outbox_events
        where event_type = 'share.amount_value_set'
    ),
    1::bigint,
    'admin edit emits an outbox event'
);
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    (
        select reason
        from public.share_price_snapshots
        order by published_at desc, id desc
        limit 1
    ),
    'live',
    'admin edit publishes a live chart snapshot'
);

-- Retrying the same idempotency key returns the stored response unchanged.
select is(
    public.admin_set_share_amount_and_value(
        2000, 300000, 'real opening data',
        '60000000-0000-0000-0000-000000000007'::uuid
    ) ->> 'previous_price',
    '100.00',
    'retry returns the original previous price'
);
select is(
    (select version from public.share_state
    where id = 1),
    2::bigint,
    'retry does not advance the share-state version'
);
select is(
    (
        select count(*)
        from public.approvals
        where kind = 'valuation_adjustment' and reason = 'real opening data'
    ),
    1::bigint,
    'retry does not write a second approval'
);

-- Once shares are sold, the total value still defines the live price through
-- a net-other-assets adjustment, without touching the ledgers.
select is(
    public.admin_issue_shares(
        '11111111-1111-1111-1111-111111111111'::uuid,
        2,
        'PAY-AMOUNT-1',
        '60000000-0000-0000-0000-000000000008'::uuid
    ) ->> 'amount',
    '300.00',
    'two shares are issued at the edited price'
);
-- Every statement in a pgTAP transaction shares now(); move earlier snapshots
-- back so the final edit is deterministically the latest chart snapshot.
reset role;
update public.share_price_snapshots
set published_at = now() - interval '1 minute';

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.admin_set_share_amount_and_value(
        1, 500000, 'below sold',
        '60000000-0000-0000-0000-000000000009'::uuid
    )$$,
    'validation_failed: total shares cannot be less than sold shares%',
    'share amount cannot drop below sold shares'
);
select is(
    public.admin_set_share_amount_and_value(
        5000, 1000000, 'revalued business',
        '60000000-0000-0000-0000-000000000010'::uuid
    ) ->> 'method',
    'valuation_adjustment',
    'sold shares use the valuation adjustment path'
);
select is(
    (select authorized_shares from public.share_state
    where id = 1),
    5000::bigint,
    'authorized shares update while shares are sold'
);
select is(
    (select current_share_value from public.share_state
    where id = 1),
    200.00::numeric,
    'live price equals total value / total shares'
);
select is(
    (select net_other_assets from public.share_state
    where id = 1),
    100.00::numeric,
    'net other assets are adjusted so NAV matches the edited value'
);
select is(
    (select count(*) from public.check_balances()),
    0::bigint,
    'all invariants still pass after editing a state with sold shares'
);

-- The edited data drives pricing, report summary and chart prices.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_share_pricing() ->> 'computed_price',
    '200.00',
    'dashboard pricing reflects the edited value'
);
select is(
    public.get_share_pricing() ->> 'authorized_shares',
    '5000',
    'dashboard pricing reflects the edited share amount'
);
select is(
    public.get_share_report(30) -> 'summary' ->> 'price',
    '200.00',
    'report summary reflects the edited value'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'remaining_shares')::bigint,
    4998::bigint,
    'report remaining shares reflect the edited share amount'
);
select is(
    public.get_share_candles('1D') -> 'candles' -> -1 ->> 'close',
    '200.00',
    'latest chart candle closes at the edited price'
);

-- Privileges: authenticated/service_role only.
reset role;
select ok(
    has_function_privilege(
        'authenticated',
        'public.admin_set_share_amount_and_value(bigint, numeric, text, uuid)',
        'EXECUTE'
    ),
    'authenticated can execute the admin RPC'
);
select ok(
    not has_function_privilege(
        'anon',
        'public.admin_set_share_amount_and_value(bigint, numeric, text, uuid)',
        'EXECUTE'
    ),
    'anon cannot execute the admin RPC'
);

select * from finish();
rollback;
