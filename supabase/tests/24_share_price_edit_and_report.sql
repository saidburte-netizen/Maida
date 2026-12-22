begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- The update gate must be readable before login.
reset role;
set local role anon;
select is(
    public.get_app_requirements() ->> 'min_build',
    '0',
    'anon can read the minimum app build before login'
);
select is(
    public.get_app_requirements() ->> 'store_url',
    '',
    'anon gets the configured store URL'
);
reset role;

-- Only admins can edit the price directly.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.admin_set_share_price(
        150.00, 'member cannot edit', '50000000-0000-0000-0000-000000000001'::uuid
    )$$,
    'forbidden%',
    'a non-admin member cannot edit the share price'
);

-- Validation before any mutation.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.admin_set_share_price(
        0, 'zero is invalid', '50000000-0000-0000-0000-000000000002'::uuid
    )$$,
    'validation_failed: price must be positive%',
    'price edit rejects a non-positive target'
);
select throws_like(
    $$select public.admin_set_share_price(
        150.00, '   ', '50000000-0000-0000-0000-000000000003'::uuid
    )$$,
    'validation_failed: reason is required%',
    'price edit requires a reason'
);

-- With no shares sold, editing the price changes the offer price.
select is(
    public.admin_set_share_price(
        125.00, 'initial offer', '50000000-0000-0000-0000-000000000004'::uuid
    ) ->> 'price',
    '125.00',
    'price edit returns the new price'
);
select is(
    public.admin_set_share_price(
        125.00, 'initial offer', '50000000-0000-0000-0000-000000000004'::uuid
    ) ->> 'previous_price',
    '100.00',
    'price edit retry returns the original previous price'
);
select is(
    (select offer_price from public.share_state where id = 1),
    125.00::numeric,
    'offer price is updated while no shares are sold'
);
select is(
    (select current_share_value from public.share_state where id = 1),
    125.00::numeric,
    'current share value follows the new offer price'
);
select is(
    (select count(*)::bigint from public.approvals
     where kind = 'valuation_adjustment' and reason = 'initial offer'),
    1::bigint,
    'price edit retry does not write a second approval record'
);

-- With shares sold, the edit adjusts net other assets on the NAV formula.
select is(
    public.admin_issue_shares(
        '11111111-1111-1111-1111-111111111111'::uuid,
        2,
        'PAY-REPORT-1',
        '50000000-0000-0000-0000-000000000005'::uuid
    ) ->> 'amount',
    '250.00',
    'shares are issued at the edited live price'
);
select is(
    public.admin_set_share_price(
        150.00, 'valuation update', '50000000-0000-0000-0000-000000000006'::uuid
    ) ->> 'method',
    'valuation_adjustment',
    'price edit uses the valuation adjustment when shares are sold'
);
select is(
    (select net_other_assets from public.share_state where id = 1),
    50.00::numeric,
    'net other assets are adjusted so price equals target'
);
select is(
    (select current_share_value from public.share_state where id = 1),
    150.00::numeric,
    'current share value equals the target price'
);
select is(
    public.admin_set_share_price(
        150.00, 'valuation update', '50000000-0000-0000-0000-000000000006'::uuid
    ) ->> 'previous_price',
    '125.00',
    'price edit retry is idempotent'
);

-- A verified member can read the report and sees the adjusted state.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_share_report(30) -> 'summary' ->> 'price',
    '150.00',
    'report summary returns the current price'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'sold_shares')::bigint,
    2::bigint,
    'report summary returns sold shares'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'remaining_shares')::bigint,
    99998::bigint,
    'report summary returns remaining shares'
);
select is(
    public.get_share_report(30) -> 'summary' ->> 'pooled_cash',
    '250.00',
    'report summary returns pooled cash'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'holders')::bigint,
    1::bigint,
    'report summary counts holders with shares'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'total_issued')::bigint,
    2::bigint,
    'report summary totals issued shares'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'total_redeemed')::bigint,
    0::bigint,
    'report summary totals redeemed shares'
);
select is(
    jsonb_array_length(public.get_share_report(30) -> 'series') > 0,
    true,
    'report includes price snapshots in the series'
);
select is(
    (
        select p ->> 'price'
        from jsonb_array_elements(public.get_share_report(30) -> 'series') as p
        order by p ->> 'day' desc
        limit 1
    ),
    '150.00',
    'report series latest day reflects the edited price'
);

-- Empty series is returned as an empty array, not null.
reset role;
delete from public.share_price_snapshots;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    jsonb_array_length(public.get_share_report(7) -> 'series'),
    0,
    'report returns an empty series when there is no snapshot data'
);

-- Report and price edit grants are scoped correctly.
select ok(
    has_function_privilege(
        'anon', 'public.get_app_requirements()', 'EXECUTE'
    )
    and has_function_privilege(
        'authenticated', 'public.get_share_report(integer)', 'EXECUTE'
    )
    and has_function_privilege(
        'authenticated', 'public.admin_set_share_price(numeric, text, uuid)', 'EXECUTE'
    )
    and not has_function_privilege(
        'anon', 'public.get_share_report(integer)', 'EXECUTE'
    )
    and not has_function_privilege(
        'anon', 'public.admin_set_share_price(numeric, text, uuid)', 'EXECUTE'
    ),
    'report and price edit functions have scoped execute grants'
);

select * from finish();
rollback;
