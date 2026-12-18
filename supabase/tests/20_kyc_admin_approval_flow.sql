begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- A member can submit without any phone OTP confirmation.
-- Read auth.users as the test owner; the authenticated role cannot select it.
select is(
    (select phone_confirmed_at is null from auth.users
     where id = '77777777-7777-7777-7777-777777777777'),
    true,
    'the test member has never confirmed a phone OTP'
);
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select set_config(
    'test.kyc_id',
    public.save_registration_draft(
        'Draft Member', 'draft@test.local', 'Town', 'Worker',
        '1990-01-01', 'female', 'fayida', 'ID-777',
        'Region', 'Zone', 'Woreda', null, null
    ) ->> 'submission_id',
    true
);

-- Seed rows as the test owner; the authenticated role cannot insert directly.
reset role;
insert into public.kyc_documents (
    submission_id, member_id, doc_type, storage_path, sha256, size_bytes, status
)
values
    (
        current_setting('test.kyc_id')::uuid,
        '77777777-7777-7777-7777-777777777777', 'id_front',
        '77777777-7777-7777-7777-777777777777/id_front_a.jpg',
        repeat('a', 64), 100, 'pending'
    ),
    (
        current_setting('test.kyc_id')::uuid,
        '77777777-7777-7777-7777-777777777777', 'id_back',
        '77777777-7777-7777-7777-777777777777/id_back_b.jpg',
        repeat('b', 64), 100, 'pending'
    ),
    (
        current_setting('test.kyc_id')::uuid,
        '77777777-7777-7777-7777-777777777777', 'liveness_selfie',
        '77777777-7777-7777-7777-777777777777/liveness_c.jpg',
        repeat('c', 64), 100, 'pending'
    );
select set_config(
    'test.id_front_doc_id',
    (select id from public.kyc_documents
     where submission_id = current_setting('test.kyc_id')::uuid
       and doc_type = 'id_front' limit 1)::text,
    true
);
select set_config(
    'test.id_back_doc_id',
    (select id from public.kyc_documents
     where submission_id = current_setting('test.kyc_id')::uuid
       and doc_type = 'id_back' limit 1)::text,
    true
);
select set_config(
    'test.liveness_doc_id',
    (select id from public.kyc_documents
     where submission_id = current_setting('test.kyc_id')::uuid
       and doc_type = 'liveness_selfie' limit 1)::text,
    true
);

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select is(
    public.submit_registration(
        current_setting('test.kyc_id')::uuid,
        'd1000000-0000-0000-0000-000000000001'::uuid,
        true, 'privacy-v1'
    ) ->> 'status',
    'submitted',
    'registration submits with three documents and no OTP'
);
select is(
    (select status from public.members
     where id = '77777777-7777-7777-7777-777777777777'),
    'pending_review',
    'submission moves the member to pending review'
);
select is(
    public.submit_registration(
        current_setting('test.kyc_id')::uuid,
        'd1000000-0000-0000-0000-000000000001'::uuid,
        true, 'privacy-v1'
    ) ->> 'status',
    'submitted',
    'submission is idempotent on retry'
);

-- Member-facing status exposes the latest document state and reject reasons.
select is(
    public.get_my_kyc_status() ->> 'member_status',
    'pending_review',
    'get_my_kyc_status returns the member status'
);
select is(
    (select count(*)::integer from jsonb_array_elements(
        public.get_my_kyc_status() -> 'documents'
    )),
    3,
    'get_my_kyc_status lists the three latest documents'
);

-- Per-document rejection moves the submission to needs_changes.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true
);
select public.review_document(
    current_setting('test.id_back_doc_id')::uuid, 'approved', null
);
select public.review_document(
    current_setting('test.liveness_doc_id')::uuid, 'approved', null
);
select set_config(
    'test.rejected_doc_id',
    public.review_document(
        current_setting('test.id_front_doc_id')::uuid,
        'rejected', 'ID photo is blurry'
    ) ->> 'document_id',
    true
);
reset role;
select is(
    (select status from public.kyc_submissions
     where id = current_setting('test.kyc_id')::uuid),
    'needs_changes',
    'a rejected document puts the submission in needs_changes'
);

reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select is(
    public.get_my_kyc_status() -> 'submission' ->> 'status',
    'needs_changes',
    'the member sees needs_changes on the waiting page'
);
select is(
    (
        select d ->> 'reject_reason'
        from jsonb_array_elements(public.get_my_kyc_status() -> 'documents') as d
        where d ->> 'doc_type' = 'id_front'
    ),
    'ID photo is blurry',
    'the member sees the admin reject reason'
);
select throws_like(
    $$select public.resubmit_registration(
        current_setting('test.kyc_id')::uuid,
        'd2000000-0000-0000-0000-000000000001'::uuid
    )$$,
    'validation_failed: replace every rejected document first%',
    'resubmission is blocked until a rejected document is replaced'
);
select throws_like(
    $$select public.get_kyc_submission_detail(
        current_setting('test.kyc_id')::uuid
    )$$,
    'forbidden%',
    'members cannot read the admin submission detail'
);

-- Replace the rejected document and resubmit.
reset role;
insert into public.kyc_documents (
    submission_id, member_id, doc_type, storage_path, sha256, size_bytes,
    status, created_at
)
values (
    current_setting('test.kyc_id')::uuid,
    '77777777-7777-7777-7777-777777777777', 'id_front',
    '77777777-7777-7777-7777-777777777777/id_front_'
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa.jpg',
    repeat('d', 64), 100, 'pending', clock_timestamp()
);
select set_config(
    'test.replacement_doc_id',
    (select id from public.kyc_documents
     where submission_id = current_setting('test.kyc_id')::uuid
       and storage_path like '%aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa.jpg'
     limit 1)::text,
    true
);
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select is(
    public.resubmit_registration(
        current_setting('test.kyc_id')::uuid,
        'd2000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'status',
    'submitted',
    'the member can resubmit after replacing the rejected document'
);
select is(
    public.resubmit_registration(
        current_setting('test.kyc_id')::uuid,
        'd2000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'status',
    'submitted',
    'resubmission is idempotent on retry'
);

-- Admin detail includes member, profile and document storage paths.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true
);
select is(
    public.get_kyc_submission_detail(
        current_setting('test.kyc_id')::uuid
    ) -> 'member' ->> 'full_name',
    'Draft Member',
    'admin detail includes member information'
);
select is(
    (
        select count(*)::integer from jsonb_array_elements(
            public.get_kyc_submission_detail(
                current_setting('test.kyc_id')::uuid
            ) -> 'documents'
        )
    ),
    3,
    'admin detail lists the three latest documents'
);

-- Approve every document and the whole application.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true
);
select public.review_document(
    current_setting('test.replacement_doc_id')::uuid, 'approved', null
);
select throws_like(
    $$select public.review_document(
        current_setting('test.replacement_doc_id')::uuid,
        'approved', null
    )$$,
    'conflict: document is not pending review%',
    'a reviewed document cannot be approved twice'
);
select is(
    public.decide_registration(
        current_setting('test.kyc_id')::uuid, 'approve', null, null
    ) ->> 'status',
    'approved',
    'the admin can approve once all three documents are approved'
);
select is(
    (select status from public.members
     where id = '77777777-7777-7777-7777-777777777777'),
    'verified',
    'approval promotes the member to verified for the full dashboard'
);
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true
);
select is(
    public.get_my_kyc_status() ->> 'member_status',
    'verified',
    'final status read reports verified'
);

select ok(
    has_function_privilege(
        'authenticated', 'public.resubmit_registration(uuid, uuid)', 'EXECUTE'
    )
    and has_function_privilege(
        'authenticated', 'public.get_my_kyc_status()', 'EXECUTE'
    )
    and has_function_privilege(
        'authenticated', 'public.get_kyc_submission_detail(uuid)', 'EXECUTE'
    ),
    'authenticated users can call the new member-facing RPCs'
);

select * from finish();
rollback;
