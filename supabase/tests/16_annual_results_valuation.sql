begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- The admin also sits on the control committee so one person can attempt to
-- approve their own annual results and hit the maker-checker guard.
insert into public.staff_roles (user_id, role)
values ('66666666-6666-6666-6666-666666666666', 'control_committee')
on conflict (user_id, role) do nothing;

-- Settings are owner-controlled and read by the functions.
select is(
    public.setting_text('valuation_share_basis', null),
    'authorized',
    'EPS/VPS default denominator is all authorized shares'
);
select is(
    public.setting_text('fiscal_year_end_ethiopian', null),
    'Sene 30',
    'fiscal year end is stored as an Ethiopian date label'
);

-- A real purchase keeps the share state, ledgers, holdings and snapshots
-- consistent while giving us a non-zero sold-share population.
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111111',
    true
);
select public.request_share_purchase(
    1000,
    'a0000000-0000-0000-0000-000000000001'::uuid
);

reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '22222222-2222-2222-2222-222222222222',
    true
);
select public.confirm_share_purchase(
    (
        select r.id
        from public.share_requests as r
        where r.idempotency_key = 'a0000000-0000-0000-0000-000000000001'
    ),
    100000.00,
    'BANK-ANNUAL-1',
    'a0000000-0000-0000-0000-000000000002'::uuid
);

reset role;
select is(
    (select s.sold_shares from public.share_state as s where s.id = 1),
    1000::bigint,
    'fixture purchase issued 1000 shares'
);

-- No approved results yet: the member card has nothing audited to show.
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111111',
    true
);
select is(
    public.get_valuation_metrics(),
    null::jsonb,
    'no approved annual results returns null metrics'
);

-- Write RPCs are staff-only, and direct table access is revoked.
select throws_like(
    $$select public.record_annual_results(
        2024, 1200.00, 50000.00, 20000.00, 15000.00, 1000,
        'AUD-2024.pdf', 'e0000000-0000-0000-0000-000000000001'::uuid
    )$$,
    'forbidden%',
    'ordinary member cannot record annual results'
);
select throws_like(
    $$select public.approve_annual_results(
        '00000000-0000-0000-0000-000000000000'::uuid
    )$$,
    'forbidden%',
    'ordinary member cannot approve annual results'
);
select is(
    has_table_privilege('authenticated', 'public.annual_results', 'SELECT'),
    false,
    'authenticated cannot read annual results directly'
);
select is(
    has_function_privilege(
        'anon',
        'public.get_valuation_metrics()',
        'EXECUTE'
    ),
    false,
    'anonymous cannot call valuation metrics'
);
select is(
    has_function_privilege(
        'authenticated',
        'public.record_annual_results(integer,numeric,numeric,numeric,numeric,bigint,text,uuid)',
        'EXECUTE'
    ),
    true,
    'authenticated can call the guarded record RPC'
);

-- Treasurer records the first audited year as a draft.
reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '33333333-3333-3333-3333-333333333333',
    true
);
select public.record_annual_results(
    2024,
    1200.00,
    50000.00,
    20000.00,
    15000.00,
    1000,
    'AUD-2024.pdf',
    'e0000000-0000-0000-0000-000000000001'::uuid
);
select is(
    (select a.status from public.annual_results as a where a.fiscal_year = 2024),
    'draft',
    'treasurer records a draft annual result'
);
select is(
    (
        select a.fiscal_year_end_date
        from public.annual_results as a
        where a.fiscal_year = 2024
    ),
    'Sene 30',
    'record snapshots the configured fiscal year end'
);
select is(
    (
        select a.sold_shares_at_year_end
        from public.annual_results as a
        where a.fiscal_year = 2024
    ),
    1000::bigint,
    'record snapshots sold shares from share_state'
);
select is(
    (
        select a.status
        from public.approvals as a
        where a.kind = 'annual_results'
          and a.payload ->> 'annual_result_id' = (
              select a2.id::text
              from public.annual_results as a2
              where a2.fiscal_year = 2024
          )
    ),
    'pending',
    'recording annual results creates a pending approval'
);

-- A draft is invisible in the member valuation card.
reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111111',
    true
);
select is(
    public.get_valuation_metrics(),
    null::jsonb,
    'draft annual results are invisible to members'
);

-- The creator cannot approve their own submission.
reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '66666666-6666-6666-6666-666666666666',
    true
);
select public.record_annual_results(
    2020,
    100.00,
    1000.00,
    500.00,
    400.00,
    100,
    'AUD-2020.pdf',
    'e0000000-0000-0000-0000-000000000002'::uuid
);
select throws_like(
    $$select public.approve_annual_results((
        select a.id from public.annual_results as a where a.fiscal_year = 2020
    ))$$,
    'approval_required%',
    'the creator cannot approve their own annual results'
);

-- Board chair approves the 2024 result.
reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '44444444-4444-4444-4444-444444444444',
    true
);
select public.approve_annual_results((
    select a.id from public.annual_results as a where a.fiscal_year = 2024
));
select is(
    (select a.status from public.annual_results as a where a.fiscal_year = 2024),
    'approved',
    'board chair approves the annual result'
);
select is(
    (
        select a.status
        from public.approvals as a
        where a.kind = 'annual_results'
          and a.payload ->> 'annual_result_id' = (
              select a2.id::text
              from public.annual_results as a2
              where a2.fiscal_year = 2024
          )
    ),
    'approved',
    'the matching annual-results approval is approved'
);

-- Hand-computed case 1: (50000 - 20000) / 1000 = 30.00 VPS;
-- 1200 / 1000 = 1.20 EPS. Approval applies VPS automatically.
reset role;
select is(
    (select s.current_share_value from public.share_state as s where s.id = 1),
    30.00::numeric,
    'approval automatically applies the audited VPS to current share value'
);
select is(
    (select s.offer_price from public.share_state as s where s.id = 1),
    100.00::numeric,
    'automatic VPS does not change the offer price'
);
select is(
    (
        select count(*)::integer
        from public.outbox_events as e
        where e.event_type = 'valuation.auto_applied'
          and e.payload ->> 'annual_result_id' = (
              select a.id::text
              from public.annual_results as a
              where a.fiscal_year = 2024
          )
    ),
    1,
    'automatic valuation writes an outbox event'
);
select is(
    (
        select count(*)::integer
        from public.audit_log as l
        where l.action = 'valuation.auto_applied'
          and l.entity = 'annual_results'
          and l.entity_id = (
              select a.id::text
              from public.annual_results as a
              where a.fiscal_year = 2024
          )
    ),
    1,
    'automatic valuation writes an audit event'
);

reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111111',
    true
);
select is(
    public.get_valuation_metrics() ->> 'eps',
    '1.20',
    'EPS is audited net surplus divided by authorized shares'
);
select is(
    public.get_valuation_metrics() ->> 'vps',
    '30.00',
    'VPS is net assets divided by authorized shares'
);
select is(
    public.get_valuation_metrics() ->> 'net_assets',
    '30000.00',
    'net assets are total assets minus total liabilities'
);
select is(
    public.get_valuation_metrics() ->> 'fiscal_year',
    '2024',
    'metrics identify the approved fiscal year'
);
select is(
    public.get_valuation_metrics() ->> 'fiscal_year_end_date',
    'Sene 30',
    'metrics expose the stored fiscal year end'
);
select is(
    public.get_valuation_metrics() ->> 'share_basis',
    'authorized',
    'metrics expose the configured share basis'
);
select is(
    public.get_valuation_metrics() ->> 'source',
    'audited',
    'metrics are marked as audited'
);
select throws_like(
    $$select public.list_annual_results()$$,
    'forbidden%',
    'ordinary members cannot list annual results'
);

reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '33333333-3333-3333-3333-333333333333',
    true
);
select is(
    public.list_annual_results() -> 0 ->> 'fiscal_year',
    '2024',
    'staff list shows the latest fiscal year first'
);
select is(
    public.list_annual_results() -> 0 ->> 'status',
    'approved',
    'staff list exposes the annual-results status'
);

-- Approved rows are append-only.
reset role;
select throws_like(
    $$update public.annual_results
      set total_assets = 1.00
      where fiscal_year = 2024$$,
    'forbidden%',
    'approved annual results cannot be updated'
);
select throws_like(
    $$delete from public.annual_results where fiscal_year = 2024$$,
    'forbidden%',
    'approved annual results cannot be deleted'
);

-- Replaying the same idempotency key returns the original row.
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '33333333-3333-3333-3333-333333333333',
    true
);
select is(
    (
        public.record_annual_results(
            2024,
            1200.00,
            50000.00,
            20000.00,
            15000.00,
            1000,
            'AUD-2024.pdf',
            'e0000000-0000-0000-0000-000000000001'::uuid
        ) ->> 'id'
    ),
    (
        select a.id::text
        from public.annual_results as a
        where a.fiscal_year = 2024
    ),
    'replaying an idempotency key returns the original annual result'
);
select is(
    (
        public.record_annual_results(
            2024,
            1200.00,
            50000.00,
            20000.00,
            15000.00,
            1000,
            'AUD-2024.pdf',
            'e0000000-0000-0000-0000-000000000001'::uuid
        ) ->> 'replayed'
    ),
    'true',
    'a replay is flagged in the response'
);
select throws_like(
    $$select public.record_annual_results(
        2024, 1200.00, 50000.00, 20000.00, 15000.00, 1000,
        'AUD-2024.pdf', 'e0000000-0000-0000-0000-000000000005'::uuid
    )$$,
    'validation_failed: fiscal year already recorded',
    'a duplicate fiscal year is rejected'
);

-- Switch the owner setting to sold shares. Hand-computed case 2:
-- 2025 total shares are 2000, but sold shares at year end are 1000.
-- (20000 - 25000) / 1000 = -5.00 VPS; -500 / 1000 = -0.50 EPS.
-- Negative VPS is approved but must not change the live share value.
reset role;
update public.app_settings
set value = '"sold"'::jsonb
where key = 'valuation_share_basis';

set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '33333333-3333-3333-3333-333333333333',
    true
);
select public.record_annual_results(
    2025,
    -500.00,
    20000.00,
    25000.00,
    10000.00,
    2000,
    'AUD-2025.pdf',
    'e0000000-0000-0000-0000-000000000003'::uuid
);
select is(
    (
        select a.sold_shares_at_year_end
        from public.annual_results as a
        where a.fiscal_year = 2025
    ),
    1000::bigint,
    'sold shares at year end come from share_state at record time'
);
reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '44444444-4444-4444-4444-444444444444',
    true
);
select is(
    public.approve_annual_results((
        select a.id from public.annual_results as a where a.fiscal_year = 2025
    )) ->> 'valuation_applied',
    'false',
    'negative VPS is not applied to the live share value'
);
select is(
    (select s.current_share_value from public.share_state as s where s.id = 1),
    30.00::numeric,
    'negative VPS leaves the current share value unchanged'
);
select is(
    (select s.offer_price from public.share_state as s where s.id = 1),
    100.00::numeric,
    'negative VPS leaves the offer price unchanged'
);
reset role;
select is(
    (
        select count(*)::integer
        from public.notifications as n
        where n.kind = 'valuation.skipped'
          and n.data ->> 'fiscal_year' = '2025'
    ),
    (
        select count(distinct sr.user_id)::integer
        from public.staff_roles as sr
        where sr.role in ('board_chair', 'admin')
    ),
    'negative VPS notifies the board chair and admin'
);
select is(
    (
        select count(*)::integer
        from public.outbox_events as e
        where e.event_type = 'valuation.skipped'
          and e.payload ->> 'fiscal_year' = '2025'
    ),
    1,
    'skipped auto valuation writes an outbox event'
);

reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111111',
    true
);
select is(
    public.get_valuation_metrics() ->> 'eps',
    '-0.50',
    'sold-share basis uses sold shares for negative EPS'
);
select is(
    public.get_valuation_metrics() ->> 'vps',
    '-5.00',
    'sold-share basis uses sold shares for negative VPS'
);
select is(
    public.get_valuation_metrics() ->> 'net_assets',
    '-5000.00',
    'net assets can be negative'
);
select is(
    public.get_valuation_metrics() ->> 'share_basis',
    'sold',
    'metrics follow the owner setting'
);

-- Hand-computed case 3: zero shares never divide by zero. The setting is
-- switched back to authorized shares and the year-end count is zero.
reset role;
update public.app_settings
set value = '"authorized"'::jsonb
where key = 'valuation_share_basis';

set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '33333333-3333-3333-3333-333333333333',
    true
);
select public.record_annual_results(
    2026,
    0.00,
    10000.00,
    5000.00,
    5000.00,
    0,
    'AUD-2026.pdf',
    'e0000000-0000-0000-0000-000000000004'::uuid
);
reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '44444444-4444-4444-4444-444444444444',
    true
);
select is(
    public.approve_annual_results((
        select a.id from public.annual_results as a where a.fiscal_year = 2026
    )) ->> 'valuation_applied',
    'false',
    'zero shares cannot apply a VPS'
);
reset role;
select is(
    (
        select count(*)::integer
        from public.notifications as n
        where n.kind = 'valuation.skipped'
          and n.data ->> 'fiscal_year' = '2026'
    ),
    (
        select count(distinct sr.user_id)::integer
        from public.staff_roles as sr
        where sr.role in ('board_chair', 'admin')
    ),
    'zero shares notifies the board chair and admin'
);

reset role;
set local role service_role;
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111111',
    true
);
select is(
    public.get_valuation_metrics() -> 'eps',
    'null'::jsonb,
    'zero shares returns null EPS instead of dividing by zero'
);
select is(
    public.get_valuation_metrics() -> 'vps',
    'null'::jsonb,
    'zero shares returns null VPS instead of dividing by zero'
);
select is(
    public.get_valuation_metrics() ->> 'net_assets',
    '5000.00',
    'net assets still return when shares are zero'
);
select is(
    public.get_valuation_metrics() ->> 'fiscal_year',
    '2026',
    'the latest approved fiscal year is used'
);

-- Invalid setting values fail closed.
reset role;
update public.app_settings
set value = '"bad"'::jsonb
where key = 'valuation_share_basis';

set local role service_role;
select throws_like(
    $$select public.get_valuation_metrics()$$,
    'validation_failed%',
    'invalid share basis fails closed'
);

reset role;
update public.app_settings
set value = '"authorized"'::jsonb
where key = 'valuation_share_basis';

-- The health probe covers the new RPC surface and approval invariants.
set local role service_role;
select is(
    public.smoke_check() ->> 'healthy',
    'true',
    'smoke_check remains healthy with audited results'
);

select * from finish();
rollback;
