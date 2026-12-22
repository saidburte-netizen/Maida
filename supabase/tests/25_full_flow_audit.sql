begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Step 1: register (draft -> submitted) with KYC documents.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select set_config(
    'test.flow_kyc_id',
    public.save_registration_draft(
        'Flow Member', 'flow@test.local', 'Addis Ababa', 'Worker',
        '1990-01-01', 'female', 'fayida', 'ID-FLOW',
        'Region', 'Zone', 'Woreda', null, null
    ) ->> 'submission_id',
    true
);

reset role;
insert into public.kyc_documents (
    submission_id, member_id, doc_type, storage_path, sha256, size_bytes, status
)
values
    (
        current_setting('test.flow_kyc_id')::uuid,
        '77777777-7777-7777-7777-777777777777', 'id_front',
        '77777777-7777-7777-7777-777777777777/flow_front.jpg',
        repeat('f', 64), 100, 'pending'
    ),
    (
        current_setting('test.flow_kyc_id')::uuid,
        '77777777-7777-7777-7777-777777777777', 'id_back',
        '77777777-7777-7777-7777-777777777777/flow_back.jpg',
        repeat('e', 64), 100, 'pending'
    ),
    (
        current_setting('test.flow_kyc_id')::uuid,
        '77777777-7777-7777-7777-777777777777', 'liveness_selfie',
        '77777777-7777-7777-7777-777777777777/flow_selfie.jpg',
        repeat('d', 64), 100, 'pending'
    );

select set_config(
    'test.flow_front_id',
    (select id from public.kyc_documents
     where submission_id = current_setting('test.flow_kyc_id')::uuid
       and doc_type = 'id_front'
     limit 1)::text,
    true
);
select set_config(
    'test.flow_back_id',
    (select id from public.kyc_documents
     where submission_id = current_setting('test.flow_kyc_id')::uuid
       and doc_type = 'id_back'
     limit 1)::text,
    true
);
select set_config(
    'test.flow_selfie_id',
    (select id from public.kyc_documents
     where submission_id = current_setting('test.flow_kyc_id')::uuid
       and doc_type = 'liveness_selfie'
     limit 1)::text,
    true
);

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select is(
    public.submit_registration(
        current_setting('test.flow_kyc_id')::uuid,
        '50000000-0000-0000-0000-000000000010'::uuid,
        true, 'privacy-v1'
    ) ->> 'status',
    'submitted',
    'flow: registration submits with KYC documents'
);

-- Step 2: KYC approval verifies the member.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true
);
select public.review_document(
    current_setting('test.flow_front_id')::uuid, 'approved', null
);
select public.review_document(
    current_setting('test.flow_back_id')::uuid, 'approved', null
);
select public.review_document(
    current_setting('test.flow_selfie_id')::uuid, 'approved', null
);
select is(
    public.decide_registration(
        current_setting('test.flow_kyc_id')::uuid, 'approve', null, null
    ) ->> 'status',
    'approved',
    'flow: admin approves registration after KYC documents'
);
select is(
    (select status from public.members
     where id = '77777777-7777-7777-7777-777777777777'),
    'verified',
    'flow: approved member is verified'
);

-- Step 3: member requests shares.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select is(
    public.request_share_purchase(
        2, '50000000-0000-0000-0000-000000000011'::uuid
    ) ->> 'status',
    'pending',
    'flow: member creates a pending purchase request'
);

-- Step 4: admin confirms at the live price.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true
);
select is(
    public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = '50000000-0000-0000-0000-000000000011'::uuid),
        200.00, 'FLOW-PAY-1', '50000000-0000-0000-0000-000000000012'::uuid
    ) ->> 'amount',
    '200.00',
    'flow: admin confirms the purchase at the live price'
);
select is(
    (select shares from public.member_holdings
     where member_id = '77777777-7777-7777-7777-777777777777'),
    2::bigint,
    'flow: confirmed shares are added to the member holding'
);

-- Step 5: admin sells and redeems shares through Cash & shares.
select is(
    public.admin_issue_shares(
        '11111111-1111-1111-1111-111111111111'::uuid,
        1, 'FLOW-SELL-1', '50000000-0000-0000-0000-000000000013'::uuid
    ) ->> 'amount',
    '100.00',
    'flow: admin sells one share at the live price'
);
select is(
    public.admin_redeem_shares(
        '77777777-7777-7777-7777-777777777777'::uuid,
        1, 'FLOW-REDEEM-1', '50000000-0000-0000-0000-000000000014'::uuid
    ) ->> 'amount',
    '100.00',
    'flow: admin redeems one share at the live price'
);

-- Step 6: income and expense adjustments change pooled cash and price.
select is(
    public.post_cash_entry(
        'income', 'in', 50.00, 'Flow income',
        '50000000-0000-0000-0000-000000000015'::uuid
    ) ->> 'status',
    'posted',
    'flow: income adjustment posts to pooled cash'
);
select is(
    public.post_cash_entry(
        'expense', 'out', 20.00, 'Flow expense',
        '50000000-0000-0000-0000-000000000016'::uuid
    ) ->> 'status',
    'posted',
    'flow: expense adjustment posts to pooled cash'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    230.00::numeric,
    'flow: pooled cash equals share cash plus income minus expense'
);

-- Step 7: admin edits the price with a reason; NAV absorbs the difference.
select is(
    public.admin_set_share_price(
        150.00, 'Flow price edit',
        '50000000-0000-0000-0000-000000000017'::uuid
    ) ->> 'price',
    '150.00',
    'flow: price edit returns the new live price'
);
select is(
    (select net_other_assets from public.share_state where id = 1),
    70.00::numeric,
    'flow: price edit adjusts net other assets to hit the target price'
);

-- Step 8: report reflects the complete flow.
select is(
    public.get_share_report(30) -> 'summary' ->> 'price',
    '150.00',
    'flow: report summary price matches the edited price'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'sold_shares')::bigint,
    2::bigint,
    'flow: report summary sold shares matches the ledger'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'remaining_shares')::bigint,
    99998::bigint,
    'flow: report summary remaining shares is correct'
);
select is(
    public.get_share_report(30) -> 'summary' ->> 'pooled_cash',
    '230.00',
    'flow: report summary pooled cash matches the state'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'holders')::bigint,
    2::bigint,
    'flow: report summary counts both remaining holders'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'total_issued')::bigint,
    3::bigint,
    'flow: report summary totals all issued shares'
);
select is(
    (public.get_share_report(30) -> 'summary' ->> 'total_redeemed')::bigint,
    1::bigint,
    'flow: report summary totals all redeemed shares'
);
select is(
    (
        select p ->> 'price'
        from jsonb_array_elements(public.get_share_report(30) -> 'series') as p
        order by p ->> 'day' desc
        limit 1
    ),
    '150.00',
    'flow: report series latest price reflects the edit'
);

select * from finish();
rollback;
