begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Both tables that drive the live price card must be in the realtime
-- publication, so the app receives an event when either one changes.
reset role;
select ok(
    exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'share_state'
    ),
    'share_state is published for realtime'
);
select ok(
    exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'share_price_snapshots'
    ),
    'share_price_snapshots is published for realtime'
);

reset role;
select is(
    (select value #>> '{}' from public.app_settings where key = 'price_update_hours'),
    '0',
    'live mode is active in this schema'
);

-- First read in this session publishes the offer-price snapshot.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_share_pricing() ->> 'computed_price',
    '100.00',
    'initial live price is the offer price'
);

-- now() is constant inside a test transaction, so space the initial snapshot
-- out to make "latest snapshot" ordering deterministic for the assertions.
reset role;
update public.share_price_snapshots
set published_at = now() - interval '1 hour'
where basis = 'offer' and sold_shares = 0;

-- A share/cash change updates share_state; the live trigger publishes a new
-- snapshot in the same transaction/session.
reset role;
set local role service_role;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
update public.share_state
set pooled_cash = 300.00,
    sold_shares = 2,
    sold_value = 300.00,
    current_share_value = 150.00
where id = 1;
reset role;
select is(
    (select price from public.share_price_snapshots order by published_at desc limit 1),
    150.00::numeric,
    'share_state change published a recomputed snapshot'
);

-- The same session now reads the new computed price from get_share_pricing.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_share_pricing() ->> 'live_mode',
    'true',
    'pricing remains in live mode after the change'
);
select is(
    public.get_share_pricing() ->> 'pooled_cash',
    '300.00',
    'pricing reflects the updated pooled cash'
);
select is(
    public.get_share_pricing() ->> 'computed_price',
    '150.00',
    'computed price updates immediately after the cash/share change'
);
select is(
    public.list_share_price_history(10) -> 0 ->> 'price',
    '150.00',
    'price history exposes the new live price in the same session'
);

select * from finish();
rollback;
