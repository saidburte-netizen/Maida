begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(8);

-- Member submits a national ID document.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.submit_kyc_document(
        'national_id',
        '11111111-1111-1111-1111-111111111111/national_id.jpg'
    ) ->> 'status',
    'pending',
    'member can submit a KYC document'
);
select is(
    (select count(*)::integer from public.list_my_kyc_documents()),
    1,
    'member sees their submitted document'
);

-- Ordinary member cannot read the review queue.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111112', true);
select throws_like(
    $$select * from public.list_kyc_queue()$$,
    'forbidden%',
    'ordinary member cannot read the KYC queue'
);

-- Reviewer sees and approves it.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select is(
    (select count(*)::integer from public.list_kyc_queue('pending')),
    1,
    'reviewer sees the pending KYC document'
);
select public.review_kyc_document(
    (select document_id from public.list_kyc_queue('pending')),
    'approved',
    null
);
select is(
    (select count(*)::integer from public.list_kyc_queue('pending')),
    0,
    'approved document leaves the pending queue'
);
select is(
    (select count(*)::integer from public.list_kyc_queue('approved')),
    1,
    'approved queue contains the document'
);

-- Member sees the decision and receives a notification.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    (select status from public.list_my_kyc_documents() limit 1),
    'approved',
    'member sees the approved document'
);
select ok(
    (select count(*)::integer from public.list_my_notifications(true)) >= 1,
    'KYC decision creates a member notification'
);

select * from finish();
rollback;
