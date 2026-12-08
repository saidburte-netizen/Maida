begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

select ok(
    not has_table_privilege('authenticated', 'public.kyc_submissions', 'INSERT')
    and not has_table_privilege('authenticated', 'public.kyc_submissions', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.kyc_submissions', 'DELETE'),
    'members cannot write KYC submissions directly'
);
select ok(
    not has_table_privilege('authenticated', 'public.members_kyc_profile', 'INSERT')
    and not has_table_privilege('authenticated', 'public.members_kyc_profile', 'UPDATE'),
    'members cannot write KYC profiles directly'
);
select ok(
    exists (
        select 1 from pg_policies
        where schemaname = 'storage' and tablename = 'objects'
          and policyname = 'member_ids_direct_access_limiter'
          and permissive = 'RESTRICTIVE'
    ),
    'staff cross-member storage access is restricted to the signed-URL function'
);

set local role anon;
select throws_like(
    $$select public.save_registration_draft(
        'Name', 'name@example.test', 'Town', 'Work', '1990-01-01',
        'female', 'fayida', 'ID-1', 'Region', 'Zone', 'Woreda', null, null
    )$$,
    'forbidden: authentication required%',
    'anonymous callers cannot save a registration draft'
);
reset role;

update auth.users set phone_confirmed_at = now()
where id = '77777777-7777-7777-7777-777777777777';
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select set_config(
    'test.kyc_submission_id',
    public.save_registration_draft(
        'Draft Member', 'draft@test.local', 'Town', 'Worker',
        '1990-01-01', 'female', 'fayida', 'ID-777',
        'Region', 'Zone', 'Woreda', null, null
    ) ->> 'submission_id',
    true
);
select is(
    (
        select status from public.kyc_submissions
        where id = current_setting('test.kyc_submission_id')::uuid
    ),
    'draft',
    'member can create their own draft submission'
);
select is(
    (
        select count(*)::integer from public.members_kyc_profile
        where submission_id = current_setting('test.kyc_submission_id')::uuid
    ),
    1,
    'member can read their own restricted KYC profile'
);
select throws_like(
    $$select public.save_registration_draft(
        'Draft Member', 'draft@test.local', 'Town', 'Worker',
        '2010-01-01', 'female', 'fayida', 'ID-777',
        'Region', 'Zone', 'Woreda', null, null
    )$$,
    'validation_failed%',
    'underage registration drafts are rejected'
);
select throws_like(
    $$select public.submit_registration(
        current_setting('test.kyc_submission_id')::uuid,
        'd0000000-0000-0000-0000-000000000001',
        false, 'privacy-v1'
    )$$,
    'validation_failed: privacy consent is required%',
    'registration requires explicit privacy consent'
);
select throws_like(
    $$select public.submit_registration(
        current_setting('test.kyc_submission_id')::uuid,
        'd0000000-0000-0000-0000-000000000001',
        true, 'privacy-v1'
    )$$,
    'validation_failed%',
    'registration cannot be submitted without all three documents'
);
select throws_like(
    $$select public.get_submission_detail(
        current_setting('test.kyc_submission_id')::uuid
    )$$,
    'forbidden%',
    'members cannot access staff submission details'
);
select public.complete_registration(
    'Draft Member', 'draft@test.local', 'Town', 'Worker', null,
    '77777777-7777-7777-7777-777777777777/id.jpg'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true
);
select is(
    (
        select count(*)::integer from public.members_kyc_profile
        where submission_id = current_setting('test.kyc_submission_id')::uuid
    ),
    0,
    'another member cannot read this KYC profile'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true
);
select is(
    (
        select count(*)::integer from public.members_kyc_profile
        where submission_id = current_setting('test.kyc_submission_id')::uuid
    ),
    0,
    'staff cannot read sensitive KYC tables directly'
);
select throws_like(
    $$select public.review_member(
        '77777777-7777-7777-7777-777777777777', 'verified', 'legacy path'
    )$$,
    'forbidden: KYC approval is required%',
    'legacy member review cannot bypass KYC approval'
);
select ok(
    jsonb_array_length(public.get_review_queue('registrations', 0) -> 'items') = 0,
    'authorized secretary can read the secure review queue'
);
reset role;

select * from finish();
rollback;
