begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Live mode is the migration default.
reset role;
select is(
    (select value #>> '{}' from public.app_settings where key = 'price_update_hours'),
    '0',
    'price_update_hours defaults to live mode'
);

-- A verified member reads live pricing; the read publishes a live snapshot.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(public.get_share_pricing() ->> 'live_mode', 'true', 'live mode is reported');
select is(public.get_share_pricing() ->> 'price_update_hours', '0', 'zero hours are reported');
select is(
    public.get_share_pricing() ->> 'next_update_at',
    null::text,
    'live mode has no next update time'
);
select is(
    public.get_share_pricing() ->> 'price_basis',
    'offer',
    'no sold shares uses the offer basis'
);
select is(
    public.get_share_pricing() ->> 'computed_price',
    '100.00',
    'live price equals the offer price'
);
select is(
    (select count(*)::bigint from public.share_price_snapshots),
    1::bigint,
    'the live read inserted one snapshot'
);

-- now() is constant inside a test transaction; space the fixture snapshot out
-- so "latest snapshot" ordering is deterministic for the remaining checks.
reset role;
update public.share_price_snapshots
set published_at = now() - interval '1 hour'
where basis = 'offer' and sold_shares = 0;

-- Unverified accounts cannot read pricing or history.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true);
select throws_like(
    $$select public.get_share_pricing()$$,
    'not_verified%',
    'unverified member cannot read pricing'
);
select throws_like(
    $$select public.list_share_price_history(10)$$,
    'not_verified%',
    'unverified member cannot read price history'
);

-- A real purchase changes share_state; the AFTER UPDATE trigger publishes a
-- live snapshot using the recomputed (pooled cash / sold shares) price.
reset role;
set local role service_role;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select public.request_share_purchase(
    1,
    'e1000000-0000-0000-0000-000000000001'::uuid
);
reset role;
set local role service_role;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select public.confirm_share_purchase(
    (
        select id
        from public.share_requests
        where idempotency_key = 'e1000000-0000-0000-0000-000000000001'
    ),
    100.00,
    'LIVE-PRICE-1',
    'e1000000-0000-0000-0000-000000000002'::uuid
);
reset role;

select is(
    (select sold_shares from public.share_state where id = 1),
    1::bigint,
    'fixture purchase issued one share'
);
select is(
    (select count(*)::bigint from public.share_price_snapshots),
    2::bigint,
    'the live trigger inserted a snapshot on share_state update'
);
select is(
    (select reason from public.share_price_snapshots order by published_at desc limit 1),
    'live',
    'the live trigger marks the snapshot reason'
);
select is(
    (select basis from public.share_price_snapshots order by published_at desc limit 1),
    'computed',
    'the live trigger uses the computed basis once shares are sold'
);

-- Repeat reads in live mode are idempotent.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_share_pricing() ->> 'price_basis',
    'computed',
    'pricing reports the computed basis'
);
select is(
    public.get_share_pricing() ->> 'computed_price',
    '100.00',
    'pricing reports the computed live price'
);
select is(
    public.get_share_pricing() ->> 'live_preview_price',
    '100.00',
    'live preview matches the live price'
);
select is(
    (select count(*)::bigint from public.share_price_snapshots),
    2::bigint,
    'repeat live reads do not add snapshots'
);
select is(
    jsonb_array_length(public.list_share_price_history(10)),
    2,
    'verified member sees the live snapshots in history'
);
select is(
    public.list_share_price_history(10) -> 0 ->> 'reason',
    'live',
    'history exposes the live reason'
);

-- Snapshot mode (hours > 0) keeps the published price and schedules the next
-- update. Price-changing state updates still append a market snapshot for the
-- exchange chart; the scheduled published price is unchanged until its slot.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    public.update_setting('price_update_hours', '24'::jsonb) ->> 'changed',
    'true',
    'admin switches back to 24-hour snapshots'
);
reset role;
update public.share_state
set pooled_cash = 200.00,
    current_share_value = 200.00
where id = 1;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(public.get_share_pricing() ->> 'live_mode', 'false', 'snapshot mode is reported');
select is(
    public.get_share_pricing() ->> 'computed_price',
    '100.00',
    'the published snapshot price is used'
);
select is(
    public.get_share_pricing() ->> 'live_preview_price',
    '200.00',
    'live preview shows the recomputed value'
);
select ok(
    public.get_share_pricing() ->> 'next_update_at' is not null,
    'the next update is scheduled'
);
select is(
    (select count(*)::bigint from public.share_price_snapshots),
    3::bigint,
    'price-changing state updates append a snapshot outside live mode'
);

select * from finish();
rollback;
