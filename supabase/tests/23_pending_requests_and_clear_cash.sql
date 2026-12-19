begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Only admins can clear pooled cash that is not backed by sold shares.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.admin_clear_unbacked_cash('not allowed', '30000000-0000-0000-0000-000000000001'::uuid)$$,
    'forbidden%',
    'a non-admin member cannot clear unbacked cash'
);

reset role;
update public.share_state set sold_shares = 0, pooled_cash = 250.00 where id = 1;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);

select is(
    public.admin_clear_unbacked_cash(
        'test cleanup', '30000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'cleared',
    '250.00',
    'admin clearing reports the amount removed'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    0.00::numeric,
    'clearing sets pooled cash to zero'
);
select is(
    (select count(*)::bigint from public.cash_ledger
     where direction = 'out' and category = 'adjustment' and memo = 'test cleanup'),
    1::bigint,
    'clearing writes a cash-out adjustment ledger entry'
);

select is(
    public.admin_clear_unbacked_cash(
        'test cleanup', '30000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'cleared',
    '250.00',
    'clearing retry returns the original response'
);
select is(
    (select count(*)::bigint from public.cash_ledger
     where direction = 'out' and category = 'adjustment' and memo = 'test cleanup'),
    1::bigint,
    'clearing retry does not double-post'
);
select throws_like(
    $$select public.admin_clear_unbacked_cash('again', '30000000-0000-0000-0000-000000000003'::uuid)$$,
    'validation_failed: no pooled cash to clear%',
    'clearing is rejected when there is no pooled cash'
);

reset role;
update public.share_state set sold_shares = 1, pooled_cash = 100.00 where id = 1;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.admin_clear_unbacked_cash('backed', '30000000-0000-0000-0000-000000000004'::uuid)$$,
    'validation_failed: shares are already sold%',
    'clearing is rejected once cash is backed by sold shares'
);

-- Confirming a member request uses the live price, not the requested snapshot.
reset role;
update public.share_state
set sold_shares = 0, pooled_cash = 0, offer_price = 100.00, current_share_value = 100.00
where id = 1;
insert into public.share_requests (
    member_id, kind, shares, status, price_per_share, amount, idempotency_key
) values (
    '11111111-1111-1111-1111-111111111111',
    'purchase', 2, 'pending', 100.00, 200.00,
    '40000000-0000-0000-0000-000000000001'::uuid
);
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
        199.00, 'PAY-OLD', '40000000-0000-0000-0000-000000000002'::uuid)$$,
    'insufficient_cash%',
    'confirm rejects cash received below the amount due'
);
select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
        201.00, 'PAY-OLD', '40000000-0000-0000-0000-000000000003'::uuid)$$,
    'validation_failed: cash received 201.00 exceeds amount due 200.00%',
    'confirm rejects cash received above the amount due'
);
select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
        200.00, '  ', '40000000-0000-0000-0000-000000000004'::uuid)$$,
    'validation_failed: payment reference is required%',
    'confirm requires a payment reference'
);

reset role;
update public.share_state set offer_price = 150.00 where id = 1;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
        200.00, 'PAY-OLD', '40000000-0000-0000-0000-000000000005'::uuid)$$,
    'insufficient_cash%',
    'confirm recalculates the amount due at the live price'
);
select is(
    public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
        300.00, 'PAY-REQ-1', '40000000-0000-0000-0000-000000000006'::uuid
    ) ->> 'amount',
    '300.00',
    'confirm posts cash at the live share price'
);
select is(
    (select price_per_share from public.share_ledger
     where idempotency_key = '40000000-0000-0000-0000-000000000006'::uuid),
    150.00::numeric,
    'share ledger records the live price'
);
select is(
    (select shares from public.member_holdings
     where member_id = '11111111-1111-1111-1111-111111111111'),
    2::bigint,
    'confirm adds the requested shares to the holding'
);
select is(
    (select sold_shares from public.share_state where id = 1),
    2::bigint,
    'confirm increases sold shares'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    300.00::numeric,
    'confirm increases pooled cash by the amount received'
);
select is(
    (select status from public.share_requests
     where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
    'confirmed'::public.request_status,
    'confirm marks the request confirmed'
);
select is(
    (select cash_received from public.share_requests
     where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
    300.00::numeric,
    'confirm stores the cash received'
);
select is(
    (select payment_ref from public.share_requests
     where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
    'PAY-REQ-1',
    'confirm stores the payment reference'
);

select is(
    public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
        300.00, 'PAY-REQ-1', '40000000-0000-0000-0000-000000000006'::uuid
    ) ->> 'status',
    'confirmed',
    'confirm retry returns the original response'
);
select is(
    (select sold_shares from public.share_state where id = 1),
    2::bigint,
    'confirm retry does not issue shares twice'
);
select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000001'::uuid),
        300.00, 'PAY-REQ-2', '40000000-0000-0000-0000-000000000007'::uuid)$$,
    'validation_failed: request is already confirmed%',
    'a confirmed request cannot be confirmed again'
);

reset role;
update public.share_state set sold_shares = 0, pooled_cash = 10.00 where id = 1;
insert into public.share_requests (
    member_id, kind, shares, status, price_per_share, amount, idempotency_key
) values (
    '11111111-1111-1111-1111-111111111111',
    'purchase', 1, 'pending', 150.00, 150.00,
    '40000000-0000-0000-0000-000000000008'::uuid
);
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '40000000-0000-0000-0000-000000000008'::uuid),
        150.00, 'PAY-REQ-3', '40000000-0000-0000-0000-000000000009'::uuid)$$,
    'validation_failed: pooled cash is 10.00 with no shares sold; clear it first%',
    'confirm requires clearing unbacked cash before the first sale'
);

select * from finish();
rollback;
