begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

update auth.users set phone_confirmed_at = now()
where id = '77777777-7777-7777-7777-777777777777';

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select set_config(
    'test.kyc_previous_submission_id',
    public.save_registration_draft(
        'Draft Member', 'draft@test.local', 'Town', 'Worker',
        '1990-01-01', 'female', 'fayida', 'ID-777',
        'Region', 'Zone', 'Woreda', null, null
    ) ->> 'submission_id',
    true
);
reset role;

update public.kyc_submissions
set status = 'needs_changes'
where id = current_setting('test.kyc_previous_submission_id')::uuid;

insert into public.kyc_documents (
    submission_id, member_id, doc_type, storage_path, sha256, size_bytes,
    status, reject_reason, reviewed_by, reviewed_at
)
values
    (
        current_setting('test.kyc_previous_submission_id')::uuid,
        '77777777-7777-7777-7777-777777777777',
        'id_front',
        '77777777-7777-7777-7777-777777777777/old/id_front_pending.jpg',
        repeat('a', 64), 100, 'pending', null, null, null
    ),
    (
        current_setting('test.kyc_previous_submission_id')::uuid,
        '77777777-7777-7777-7777-777777777777',
        'id_back',
        '77777777-7777-7777-7777-777777777777/old/id_back_approved.jpg',
        repeat('b', 64), 100, 'approved', null,
        '22222222-2222-2222-2222-222222222222', now()
    ),
    (
        current_setting('test.kyc_previous_submission_id')::uuid,
        '77777777-7777-7777-7777-777777777777',
        'liveness_selfie',
        '77777777-7777-7777-7777-777777777777/old/liveness_rejected.jpg',
        repeat('c', 64), 100, 'rejected', 'Please retry',
        '22222222-2222-2222-2222-222222222222', now()
    );

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select set_config(
    'test.kyc_new_submission_id',
    public.save_registration_draft(
        'Draft Member', 'draft@test.local', 'Town', 'Worker',
        '1990-01-01', 'female', 'fayida', 'ID-777',
        'Region', 'Zone', 'Woreda', null, null
    ) ->> 'submission_id',
    true
);
reset role;

select is(
    (
        select count(*)::integer
        from public.kyc_documents
        where submission_id = current_setting('test.kyc_new_submission_id')::uuid
          and status = 'pending'
          and doc_type = 'id_front'
    ),
    1,
    'resubmission retains the still-pending document'
);
select is(
    (
        select count(*)::integer
        from public.kyc_documents
        where submission_id = current_setting('test.kyc_new_submission_id')::uuid
          and status = 'approved'
          and doc_type = 'id_back'
    ),
    1,
    'resubmission retains an approved document'
);
select is(
    (
        select count(*)::integer
        from public.kyc_documents
        where submission_id = current_setting('test.kyc_new_submission_id')::uuid
          and doc_type = 'liveness_selfie'
    ),
    0,
    'resubmission does not copy the rejected document'
);
select ok(
    not has_function_privilege(
        'authenticated', 'public.carry_pending_kyc_documents()', 'EXECUTE'
    ),
    'authenticated users cannot invoke the internal trigger function'
);

select * from finish();
rollback;
