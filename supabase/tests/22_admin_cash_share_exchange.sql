begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Only admins can quote and execute cash/share exchanges.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.admin_quote_exchange(250.75, null)$$,
    'forbidden%',
    'a non-admin member cannot quote an exchange'
);
select throws_like(
    $$select public.admin_issue_shares('11111111-1111-1111-1111-111111111111'::uuid, 1, 'P', '10000000-0000-0000-0000-000000000001'::uuid)$$,
    'forbidden%',
    'a non-admin member cannot issue shares'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);

select is(
    public.admin_quote_exchange(250.75, null) ->> 'price_per_share',
    '100.00',
    'quote uses the live offer price before shares are sold'
);
select is(
    public.admin_quote_exchange(250.75, null) ->> 'shares',
    '2',
    'quote rounds down to whole shares'
);
select is(
    public.admin_quote_exchange(250.75, null) ->> 'amount',
    '200.00',
    'quoted amount uses whole shares only'
);
select is(
    public.admin_quote_exchange(250.75, null) ->> 'remainder',
    '50.75',
    'quote reports the unspent remainder'
);
select is(
    public.admin_quote_exchange(null, 3) ->> 'amount',
    '300.00',
    'quote by share count uses the live price'
);
select throws_like(
    $$select public.admin_quote_exchange(null, null)$$,
    'validation_failed%',
    'quote requires an amount or a share count'
);

-- Cash in sells (issues) shares at the live price.
select is(
    public.admin_issue_shares(
        '11111111-1111-1111-1111-111111111111'::uuid,
        2,
        'PAY-IN-1',
        '10000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'amount',
    '200.00',
    'issue records cash in at the live price'
);
select is(
    (select shares from public.member_holdings
     where member_id = '11111111-1111-1111-1111-111111111111'::uuid),
    2::bigint,
    'issued shares are added to the member holding'
);
select is(
    (select sold_shares from public.share_state where id = 1),
    2::bigint,
    'issued shares increase sold shares'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    200.00::numeric,
    'cash in increases pooled cash'
);
select is(
    (select count(*)::bigint from public.cash_ledger
     where payment_ref = 'PAY-IN-1' and direction = 'in'),
    1::bigint,
    'the cash-in ledger entry is recorded'
);

-- Retrying with the same key returns the original result without double-posting.
select is(
    public.admin_issue_shares(
        '11111111-1111-1111-1111-111111111111'::uuid,
        2,
        'PAY-IN-1',
        '10000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'shares',
    '2',
    'issue retry returns the idempotent response'
);
select is(
    (select sold_shares from public.share_state where id = 1),
    2::bigint,
    'issue retry does not issue shares twice'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    200.00::numeric,
    'issue retry does not add cash twice'
);

select throws_like(
    $$select public.admin_issue_shares('77777777-7777-7777-7777-777777777777'::uuid, 1, 'P', '10000000-0000-0000-0000-000000000003'::uuid)$$,
    'not_verified%',
    'shares cannot be issued to an unverified member'
);
select throws_like(
    $$select public.admin_issue_shares('11111111-1111-1111-1111-111111111111'::uuid, 999999, 'P', '10000000-0000-0000-0000-000000000004'::uuid)$$,
    'insufficient_remaining_shares%',
    'issue rejects more shares than remain authorized'
);

-- Cash out redeems shares at the live price.
select is(
    public.admin_redeem_shares(
        '11111111-1111-1111-1111-111111111111'::uuid,
        1,
        'PAY-OUT-1',
        '20000000-0000-0000-0000-000000000001'::uuid
    ) ->> 'amount',
    '100.00',
    'redeem records cash out at the live price'
);
select is(
    (select shares from public.member_holdings
     where member_id = '11111111-1111-1111-1111-111111111111'::uuid),
    1::bigint,
    'redeem removes shares from the member holding'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    100.00::numeric,
    'cash out reduces pooled cash'
);
select is(
    (select count(*)::bigint from public.cash_ledger
     where payment_ref = 'PAY-OUT-1' and direction = 'out'),
    1::bigint,
    'the cash-out ledger entry is recorded'
);

select throws_like(
    $$select public.admin_redeem_shares('11111111-1111-1111-1111-111111111111'::uuid, 5, 'P', '20000000-0000-0000-0000-000000000002'::uuid)$$,
    'validation_failed: member holds 1 shares but 5 requested%',
    'redeem rejects more shares than the member holds'
);

reset role;
update public.share_state set pooled_cash = 0 where id = 1;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.admin_redeem_shares('11111111-1111-1111-1111-111111111111'::uuid, 1, 'P', '20000000-0000-0000-0000-000000000003'::uuid)$$,
    'insufficient_cash%',
    'redeem rejects a payout larger than pooled cash'
);

reset role;
update public.share_state
set sold_shares = 0, pooled_cash = 10.00
where id = 1;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.admin_issue_shares('11111111-1111-1111-1111-111111111111'::uuid, 1, 'P', '10000000-0000-0000-0000-000000000005'::uuid)$$,
    'validation_failed: pooled cash is 10.00 with no shares sold; clear it first%',
    'issue requires clearing pooled cash when no shares are sold'
);

select * from finish();
rollback;
