begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Anonymous cannot execute any market read RPC.
select ok(
    not has_function_privilege(
        'anon', 'public.get_share_candles(text, timestamptz, timestamptz)', 'EXECUTE'
    ),
    'anon cannot execute candle RPC'
);
select ok(
    not has_function_privilege('anon', 'public.get_share_market_summary()', 'EXECUTE'),
    'anon cannot execute market summary RPC'
);
select ok(
    not has_function_privilege('anon', 'public.get_share_about()', 'EXECUTE'),
    'anon cannot execute about RPC'
);
select ok(
    not has_function_privilege(
        'authenticated', 'public.capture_hourly_share_price_snapshot()', 'EXECUTE'
    ),
    'members cannot invoke the hourly snapshot job directly'
);

-- Deterministic historical snapshots and traded volume for OHLC assertions.
delete from public.share_price_snapshots;
delete from public.share_ledger;

insert into public.share_price_snapshots (
    price, basis, pooled_cash, net_other_assets, sold_shares, published_at, reason
)
values
    (100.00, 'offer', 0.00, 0.00, 0, '2026-01-01 00:02:00+00', 'test'),
    (110.00, 'computed', 330.00, 0.00, 3, '2026-01-01 00:07:00+00', 'test'),
    (105.00, 'computed', 315.00, 0.00, 3, '2026-01-01 00:09:00+00', 'test'),
    (107.00, 'computed', 321.00, 0.00, 3, '2026-01-01 00:17:00+00', 'test'),
    (120.00, 'computed', 360.00, 0.00, 3, '2026-01-01 01:10:00+00', 'test'),
    (130.00, 'computed', 390.00, 0.00, 3, '2026-01-01 02:05:00+00', 'test'),
    (140.00, 'computed', 420.00, 0.00, 3, '2026-01-02 00:30:00+00', 'test'),
    (150.00, 'computed', 450.00, 0.00, 3, '2026-01-09 00:10:00+00', 'test');

insert into public.share_ledger (
    member_id, kind, shares, price_per_share, amount,
    idempotency_key, created_at
)
values
    (
        '11111111-1111-1111-1111-111111111111', 'issue', 3, 100.00, 300.00,
        'f1000000-0000-0000-0000-000000000001', '2026-01-01 00:05:00+00'
    ),
    (
        '11111111-1111-1111-1111-111111111111', 'redeem', -1, 110.00, -110.00,
        'f1000000-0000-0000-0000-000000000002', '2026-01-01 01:10:00+00'
    );

-- Unverified and anonymous callers are refused.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true);
select throws_like(
    $$select public.get_share_candles('1D')$$,
    'forbidden%',
    'unverified member cannot read candles'
);
select throws_like(
    $$select public.get_share_market_summary()$$,
    'forbidden%',
    'unverified member cannot read the market summary'
);
select throws_like(
    $$select public.get_share_about()$$,
    'forbidden%',
    'unverified member cannot read the about panel'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.get_share_candles('2h')$$,
    'validation_failed%',
    'unsupported candle interval is refused'
);
select throws_like(
    $$select public.get_share_candles(
        '1D', '2026-01-02 00:00+00', '2026-01-01 00:00+00'
    )$$,
    'validation_failed%',
    'candle range must be ordered'
);

-- 15-minute candles: OHLC aggregation, traded volume, flat carry-forward.
select is(
    public.get_share_candles(
        '15m', '2026-01-01 00:00+00', '2026-01-01 00:30+00'
    ) ->> 'interval',
    '15m',
    '15m response reports its interval'
);
select is(
    jsonb_array_length(
        public.get_share_candles(
            '15m', '2026-01-01 00:00+00', '2026-01-01 00:30+00'
        ) -> 'candles'
    ),
    3,
    '15m range returns one candle per bucket including empty buckets'
);
select is(
    public.get_share_candles(
        '15m', '2026-01-01 00:00+00', '2026-01-01 00:30+00'
    ) -> 'candles' -> 0,
    jsonb_build_object(
        'bucket', '2026-01-01T00:00:00.000Z',
        'time', '2026-01-01T00:00:00.000Z',
        'open', '100.00', 'high', '110.00', 'low', '100.00', 'close', '105.00',
        'volume', 3
    ),
    '15m first bucket aggregates OHLC and issue volume'
);
select is(
    public.get_share_candles(
        '15m', '2026-01-01 00:00+00', '2026-01-01 00:30+00'
    ) -> 'candles' -> 1,
    jsonb_build_object(
        'bucket', '2026-01-01T00:15:00.000Z',
        'time', '2026-01-01T00:15:00.000Z',
        'open', '107.00', 'high', '107.00', 'low', '107.00', 'close', '107.00',
        'volume', 0
    ),
    '15m second bucket carries its single price and zero volume'
);
select is(
    public.get_share_candles(
        '15m', '2026-01-01 00:00+00', '2026-01-01 00:30+00'
    ) -> 'candles' -> 2,
    jsonb_build_object(
        'bucket', '2026-01-01T00:30:00.000Z',
        'time', '2026-01-01T00:30:00.000Z',
        'open', '107.00', 'high', '107.00', 'low', '107.00', 'close', '107.00',
        'volume', 0
    ),
    '15m gap bucket is a flat candle at the previous close'
);

-- 1-hour candles.
select is(
    public.get_share_candles(
        '1h', '2026-01-01 00:00+00', '2026-01-01 03:59+00'
    ) -> 'candles' -> 0,
    jsonb_build_object(
        'bucket', '2026-01-01T00:00:00.000Z',
        'time', '2026-01-01T00:00:00.000Z',
        'open', '100.00', 'high', '110.00', 'low', '100.00', 'close', '107.00',
        'volume', 3
    ),
    '1h candle aggregates snapshots and issue volume in the hour'
);
select is(
    public.get_share_candles(
        '1h', '2026-01-01 00:00+00', '2026-01-01 03:59+00'
    ) -> 'candles' -> 1,
    jsonb_build_object(
        'bucket', '2026-01-01T01:00:00.000Z',
        'time', '2026-01-01T01:00:00.000Z',
        'open', '120.00', 'high', '120.00', 'low', '120.00', 'close', '120.00',
        'volume', 1
    ),
    '1h candle counts redeemed share volume'
);
select is(
    public.get_share_candles(
        '1h', '2026-01-01 00:00+00', '2026-01-01 03:59+00'
    ) -> 'candles' -> 3,
    jsonb_build_object(
        'bucket', '2026-01-01T03:00:00.000Z',
        'time', '2026-01-01T03:00:00.000Z',
        'open', '130.00', 'high', '130.00', 'low', '130.00', 'close', '130.00',
        'volume', 0
    ),
    '1h empty hour carries the previous close flat'
);

-- 4-hour candles.
select is(
    public.get_share_candles(
        '4h', '2026-01-01 00:00+00', '2026-01-01 11:59+00'
    ) -> 'candles' -> 0,
    jsonb_build_object(
        'bucket', '2026-01-01T00:00:00.000Z',
        'time', '2026-01-01T00:00:00.000Z',
        'open', '100.00', 'high', '130.00', 'low', '100.00', 'close', '130.00',
        'volume', 4
    ),
    '4h candle aggregates all trades in the window'
);
select is(
    public.get_share_candles(
        '4h', '2026-01-01 00:00+00', '2026-01-01 11:59+00'
    ) -> 'candles' -> 1 ->> 'open',
    '130.00',
    '4h gap opens at the previous close'
);

-- 1-day candles.
select is(
    public.get_share_candles(
        '1D', '2026-01-01 00:00+00', '2026-01-03 12:00+00'
    ) -> 'candles' -> 0,
    jsonb_build_object(
        'bucket', '2026-01-01T00:00:00.000Z',
        'time', '2026-01-01T00:00:00.000Z',
        'open', '100.00', 'high', '130.00', 'low', '100.00', 'close', '130.00',
        'volume', 4
    ),
    '1D candle aggregates the day OHLC and volume'
);
select is(
    public.get_share_candles(
        '1D', '2026-01-01 00:00+00', '2026-01-03 12:00+00'
    ) -> 'candles' -> 1 ->> 'close',
    '140.00',
    '1D second day closes at the day last price'
);
select is(
    public.get_share_candles(
        '1D', '2026-01-01 00:00+00', '2026-01-03 12:00+00'
    ) -> 'candles' -> 2 ->> 'open',
    '140.00',
    '1D missing day carries the prior close'
);

-- 1-week candles.
select is(
    public.get_share_candles(
        '1W', '2025-12-29 00:00+00', '2026-01-13 00:00+00'
    ) -> 'candles' -> 0,
    jsonb_build_object(
        'bucket', '2025-12-29T00:00:00.000Z',
        'time', '2025-12-29T00:00:00.000Z',
        'open', '100.00', 'high', '140.00', 'low', '100.00', 'close', '140.00',
        'volume', 4
    ),
    '1W candle aggregates the week'
);
select is(
    public.get_share_candles(
        '1W', '2025-12-29 00:00+00', '2026-01-13 00:00+00'
    ) -> 'candles' -> 1 ->> 'open',
    '150.00',
    '1W second week opens at its snapshot price'
);
select is(
    public.get_share_candles(
        '1W', '2025-12-29 00:00+00', '2026-01-13 00:00+00'
    ) -> 'candles' -> 1 ->> 'close',
    '150.00',
    '1W second week closes at its snapshot price'
);
select is(
    public.get_share_candles(
        '1W', '2025-12-29 00:00+00', '2026-01-13 00:00+00'
    ) -> 'candles' -> 2 ->> 'close',
    '150.00',
    '1W missing week carries the previous close'
);

-- Market summary uses the live state and priced history.
reset role;
update public.share_state
set
    offer_price = 100.00,
    authorized_shares = 1000,
    sold_shares = 3,
    sold_value = 300.00,
    pooled_cash = 360.00,
    net_other_assets = 0.00,
    current_share_value = 120.00
where id = 1;
delete from public.share_price_snapshots;
insert into public.share_price_snapshots (
    price, basis, pooled_cash, net_other_assets, sold_shares, published_at, reason
)
values
    (50.00, 'computed', 150.00, 0.00, 3, clock_timestamp() - interval '40 days', 'test'),
    (90.00, 'computed', 270.00, 0.00, 3, clock_timestamp() - interval '35 days', 'test'),
    (200.00, 'computed', 600.00, 0.00, 3, clock_timestamp() - interval '20 days', 'test'),
    (95.00, 'computed', 285.00, 0.00, 3, clock_timestamp() - interval '8 days', 'test'),
    (100.00, 'computed', 300.00, 0.00, 3, clock_timestamp() - interval '2 days', 'test'),
    (110.00, 'computed', 330.00, 0.00, 3, clock_timestamp() - interval '25 hours', 'test'),
    (130.00, 'computed', 390.00, 0.00, 3, clock_timestamp() - interval '3 hours', 'test'),
    (120.00, 'computed', 360.00, 0.00, 3, clock_timestamp() - interval '1 hour', 'test');
insert into public.share_ledger (
    member_id, kind, shares, price_per_share, amount,
    idempotency_key, created_at
)
values (
    '11111111-1111-1111-1111-111111111111', 'issue', 5, 120.00, 600.00,
    'f1000000-0000-0000-0000-000000000003', clock_timestamp() - interval '1 hour'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_share_market_summary() ->> 'price',
    '120.00',
    'market summary reports the live computed price'
);
select is(
    public.get_share_market_summary() ->> 'price_basis',
    'computed',
    'market summary reports computed basis once shares are sold'
);
select is(
    public.get_share_market_summary() ->> 'change_24h_percent',
    '9.09',
    'market summary computes the 24h percentage change'
);
select is(
    public.get_share_market_summary() ->> 'change_7d_percent',
    '26.32',
    'market summary computes the 7d percentage change'
);
select is(
    public.get_share_market_summary() ->> 'change_30d_percent',
    '33.33',
    'market summary computes the 30d percentage change'
);
select is(
    public.get_share_market_summary() ->> 'high_24h',
    '130.00',
    'market summary reports the 24h high'
);
select is(
    public.get_share_market_summary() ->> 'low_24h',
    '120.00',
    'market summary reports the 24h low'
);
select is(
    public.get_share_market_summary() ->> 'volume_24h',
    '5',
    'market summary sums 24h traded share volume'
);
select is(
    public.get_share_market_summary() ->> 'all_time_high',
    '200.00',
    'market summary reports the all-time high'
);
select is(
    public.get_share_market_summary() ->> 'all_time_low',
    '50.00',
    'market summary reports the all-time low'
);
select ok(
    public.get_share_market_summary() ->> 'last_price_update' is not null,
    'market summary exposes the last price update time'
);

-- About panel reads totals and public name from live state/settings.
reset role;
update public.share_state
set
    pooled_cash = 360.00,
    net_other_assets = 40.00,
    current_share_value = 133.33
where id = 1;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    public.update_setting('share_public_name', '"Maida Test Share"'::jsonb) ->> 'changed',
    'true',
    'admin edits the public share name'
);
select throws_like(
    $$select public.update_setting('share_public_name', '""'::jsonb)$$,
    'validation_failed%',
    'blank public share name is refused'
);
select throws_like(
    $$select public.update_setting('share_market_open', '"not-bool"'::jsonb)$$,
    'validation_failed%',
    'invalid market switch is refused'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_share_about() ->> 'name',
    'Maida Test Share',
    'about panel uses the configured public share name'
);
select is(
    public.get_share_about() ->> 'authorized_shares',
    '1000',
    'about panel reports authorized shares'
);
select is(
    public.get_share_about() ->> 'offered_shares',
    '1000',
    'about panel reports offered shares'
);
select is(
    public.get_share_about() ->> 'sold_shares',
    '3',
    'about panel reports sold shares'
);
select is(
    public.get_share_about() ->> 'circulating_shares',
    '3',
    'about panel reports circulating shares'
);
select is(
    public.get_share_about() ->> 'available_shares',
    '997',
    'about panel reports available shares'
);
select is(
    public.get_share_about() ->> 'pooled_cash',
    '360.00',
    'about panel reports pooled cash'
);
select is(
    public.get_share_about() ->> 'net_other_assets',
    '40.00',
    'about panel reports net other assets'
);
select is(
    public.get_share_about() ->> 'total_nav',
    '400.00',
    'about panel reports total NAV including other assets'
);
select is(
    public.get_share_about() ->> 'offer_price',
    '100.00',
    'about panel reports the offer price'
);
select is(
    public.get_share_about() ->> 'live_price',
    '133.33',
    'about panel reports the live price'
);
select is(
    public.get_share_about() ->> 'price_basis',
    'computed',
    'about panel reports the price basis'
);
select ok(
    public.get_share_about() ->> 'last_price_update' is not null,
    'about panel reports when the price last changed'
);

-- Hourly snapshot job inserts once and then skips repeat invocations.
reset role;
delete from public.share_price_snapshots;
set local role service_role;
select is(
    public.capture_hourly_share_price_snapshot() ->> 'captured',
    'true',
    'hourly snapshot job captures a price'
);
select is(
    public.capture_hourly_share_price_snapshot() ->> 'captured',
    'false',
    'hourly snapshot job does not duplicate within the same hour'
);

reset role;
select is(
    (select count(*)::integer from public.share_price_snapshots where reason = 'hourly'),
    1,
    'hourly snapshot row is recorded'
);

-- History backfill copies immutable share history into missing daily prices.
delete from public.share_price_snapshots;
insert into public.share_snapshots (
    version, as_of, authorized_shares, sold_shares, remaining_shares,
    offer_price, sold_value, remaining_value, pooled_cash, net_other_assets,
    current_share_value, policy_code, policy_version
)
values (
    9001, '2025-06-01 12:00:00+00', 100000, 3, 99997,
    100.00, 300.00, 9999700.00, 285.00, 0.00, 95.00, 'nav_v1', 1
);
set local role service_role;
select ok(
    public.backfill_share_price_history(3650) >= 1,
    'backfill inserts missing daily price snapshots'
);
select is(
    public.backfill_share_price_history(3650),
    0,
    'backfill is idempotent on repeat'
);
reset role;
select is(
    (select price from public.share_price_snapshots
     where published_at::date = '2025-06-01'::date and reason = 'backfill'),
    95.00::numeric,
    'backfill copies the historical share snapshot price'
);

select * from finish();
rollback;
