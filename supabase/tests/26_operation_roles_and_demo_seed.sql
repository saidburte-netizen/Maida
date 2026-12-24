begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- New operational role accounts plus demo/pending member identities.
insert into auth.users (
    instance_id, id, aud, role, email, phone,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888881',
     'authenticated', 'authenticated', 'reviewer@test.local', '251988888881',
     '{}', '{"full_name":"Reviewer"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888882',
     'authenticated', 'authenticated', 'support@test.local', '251988888882',
     '{}', '{"full_name":"Support"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888883',
     'authenticated', 'authenticated', 'loan@test.local', '251988888883',
     '{}', '{"full_name":"Loan Officer"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888884',
     'authenticated', 'authenticated', 'cashier@test.local', '251988888884',
     '{}', '{"full_name":"Cashier"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888885',
     'authenticated', 'authenticated', 'accountant@test.local', '251988888885',
     '{}', '{"full_name":"Accountant"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888886',
     'authenticated', 'authenticated', 'finance@test.local', '251988888886',
     '{}', '{"full_name":"Finance Manager"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888887',
     'authenticated', 'authenticated', 'disabled@test.local', '251988888887',
     '{}', '{"full_name":"Disabled Reviewer"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888888',
     'authenticated', 'authenticated', 'demo-member@test.local', '251988888888',
     '{}', '{"full_name":"Demo Member"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888889',
     'authenticated', 'authenticated', 'pending-one@test.local', '251988888889',
     '{}', '{"full_name":"Pending One"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888890',
     'authenticated', 'authenticated', 'pending-two@test.local', '251988888890',
     '{}', '{"full_name":"Pending Two"}', now(), now()),
    ('00000000-0000-4000-8000-000000000000', '88888888-8888-4888-8888-888888888891',
     'authenticated', 'authenticated', 'provisioned@test.local', '251988888891',
     '{}', '{"full_name":"Provisioned Staff"}', now(), now())
on conflict (id) do nothing;

insert into public.staff_roles (user_id, role) values
    ('88888888-8888-4888-8888-888888888881', 'registration_reviewer'),
    ('88888888-8888-4888-8888-888888888882', 'support'),
    ('88888888-8888-4888-8888-888888888883', 'loan_officer'),
    ('88888888-8888-4888-8888-888888888884', 'cashier'),
    ('88888888-8888-4888-8888-888888888885', 'accountant'),
    ('88888888-8888-4888-8888-888888888886', 'finance_manager'),
    ('88888888-8888-4888-8888-888888888887', 'registration_reviewer')
on conflict (user_id, role) do nothing;

insert into public.staff_profiles (user_id, display_name, active) values
    ('88888888-8888-4888-8888-888888888881', 'Reviewer', true),
    ('88888888-8888-4888-8888-888888888882', 'Support', true),
    ('88888888-8888-4888-8888-888888888883', 'Loan Officer', true),
    ('88888888-8888-4888-8888-888888888884', 'Cashier', true),
    ('88888888-8888-4888-8888-888888888885', 'Accountant', true),
    ('88888888-8888-4888-8888-888888888886', 'Finance Manager', true),
    ('88888888-8888-4888-8888-888888888887', 'Disabled Reviewer', false)
on conflict (user_id) do update set active = excluded.active;

select is(
    (select array_agg(enumlabel::text order by enumsortorder)
     from pg_enum e join pg_type t on t.oid = e.enumtypid
     where t.typname = 'app_role' and enumlabel in (
         'registration_reviewer', 'support', 'cashier', 'loan_officer',
         'accountant', 'finance_manager')),
    array['registration_reviewer','support','cashier','loan_officer',
          'accountant','finance_manager'],
    'all operational roles exist in app_role'
);

-- Service-role RPCs are not callable by signed-in users.
select ok(
    not has_function_privilege('authenticated',
        'public.service_provision_staff(uuid, uuid, text, text, text, text, public.app_role)',
        'EXECUTE'),
    'authenticated users cannot call service_provision_staff'
);
select ok(
    not has_function_privilege('authenticated',
        'public.service_seed_demo_member(uuid, uuid, text, text, text, text, text)',
        'EXECUTE'),
    'authenticated users cannot call demo seed helpers'
);
select ok(
    not has_function_privilege('authenticated',
        'public.check_balances_internal()', 'EXECUTE'),
    'authenticated users cannot call check_balances_internal'
);

-- Provision through the service-only staff RPC.
set local role service_role;
select set_config(
    'test.provisioned_id',
    public.service_provision_staff(
        '66666666-6666-6666-6666-666666666666',
        '88888888-8888-4888-8888-888888888891',
        'provisioned@test.local', '+251988888891', 'Provisioned Staff',
        'Teller', 'cashier'
    ) ->> 'user_id',
    true
);
reset role;
select is(
    (select status::text from public.members
     where id = '88888888-8888-4888-8888-888888888891'),
    'verified',
    'staff provisioning creates a verified member profile'
);
select is(
    (select array_agg(role::text) from public.staff_roles
     where user_id = '88888888-8888-4888-8888-888888888891'),
    array['cashier'],
    'staff provisioning assigns the requested role'
);
select ok(
    exists (select 1 from public.audit_log
            where action = 'staff.created'
              and entity_id = '88888888-8888-4888-8888-888888888891'),
    'staff provisioning writes an audit row'
);

-- Deactivation keeps role rows for display but removes all privileges.
set local role service_role;
select public.service_update_staff(
    '66666666-6666-6666-6666-666666666666',
    '88888888-8888-4888-8888-888888888891',
    'Provisioned Staff', 'Teller', '+251988888891', 'support', false
);
reset role;
select is(
    (select active from public.staff_profiles
     where user_id = '88888888-8888-4888-8888-888888888891'),
    false,
    'service update can disable a staff account'
);
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888891', true
);
select is(
    public.get_my_profile() ->> 'staff_active',
    'false',
    'a disabled staff profile is reported as inactive'
);
select throws_like(
    $$select public.list_my_staff_tasks()$$,
    'forbidden%',
    'a disabled staff member cannot call assigned task RPCs'
);
reset role;

-- Profile/status-only updates pass no role and must preserve legacy multi-role grants.
set local role service_role;
select lives_ok(
    $$insert into public.staff_roles (user_id, role, granted_by)
      values ('88888888-8888-4888-8888-888888888891', 'secretary',
              '66666666-6666-6666-6666-666666666666')
      on conflict (user_id, role) do nothing$$,
    'legacy second role grant can be staged for preservation coverage'
);
select lives_ok(
    $$select public.service_update_staff(
        '66666666-6666-6666-6666-666666666666',
        '88888888-8888-4888-8888-888888888891',
        'Provisioned Staff', 'Teller', '+251988888891',
        null::public.app_role, false
    )$$,
    'profile/status update can omit the role option'
);
reset role;
select is(
    (select array_agg(role::text order by role::text) from public.staff_roles
     where user_id = '88888888-8888-4888-8888-888888888891'),
    array['secretary', 'support'],
    'omitting the role option preserves every existing staff role'
);
select is(
    (select active from public.staff_profiles
     where user_id = '88888888-8888-4888-8888-888888888891'),
    false,
    'role-preserving status update still applies the active flag'
);

-- Demo member seed is service-only, valid, and re-runnable.
set local role service_role;
select lives_ok(
    $$select public.service_seed_demo_member(
        '66666666-6666-6666-6666-666666666666',
        '88888888-8888-4888-8888-888888888888',
        'Demo Member', 'demo-member@test.local', '+251988888888',
        'Addis Ababa', 'Trader'
    )$$,
    'demo member seed succeeds through the service RPC'
);
select lives_ok(
    $$select public.service_seed_demo_member(
        '66666666-6666-6666-6666-666666666666',
        '88888888-8888-4888-8888-888888888888',
        'Demo Member', 'demo-member@test.local', '+251988888888',
        'Addis Ababa', 'Trader'
    )$$,
    'demo member seed can be recreated'
);
reset role;
select is(
    (select shares from public.member_holdings
     where member_id = '88888888-8888-4888-8888-888888888888'),
    25::bigint,
    'demo member has 25 demo shares after reseeding'
);
select is(
    (select count(*)::integer from public.share_ledger
     where member_id = '88888888-8888-4888-8888-888888888888'),
    1,
    'demo member reseeding does not duplicate share ledger rows'
);
select is(
    (select count(*)::integer from public.course_enrollments as e
     join public.course_offerings as o on o.id = e.offering_id
     join public.courses as c on c.id = o.course_id
     where e.member_id = '88888888-8888-4888-8888-888888888888'
       and e.status = 'approved' and c.status = 'published'),
    1,
    'demo member has one approved enrollment in a published course'
);
select is(
    (select count(*)::integer from public.notifications
     where user_id = '88888888-8888-4888-8888-888888888888'
       and kind = 'demo_welcome'),
    1,
    'demo member has a demo welcome notification'
);
select is(
    (select count(*)::integer from public.check_balances_internal()),
    0,
    'demo member seed preserves ledger and balance invariants'
);

-- Demo reviewer seed.
set local role service_role;
select public.service_seed_demo_reviewer(
    '66666666-6666-6666-6666-666666666666',
    '88888888-8888-4888-8888-888888888881',
    'Reviewer', 'reviewer@test.local', '+251988888881'
);
reset role;
select is(
    (select role::text from public.staff_roles
     where user_id = '88888888-8888-4888-8888-888888888881'),
    'registration_reviewer',
    'demo reviewer seed assigns registration_reviewer'
);

-- Storage placeholders for pending demo registrations.
insert into storage.objects (bucket_id, name, metadata) values
    ('member-ids', '88888888-8888-4888-8888-888888888889/seed/id_front.jpg',
     '{"mimetype":"image/jpeg","size":1000}'),
    ('member-ids', '88888888-8888-4888-8888-888888888889/seed/id_back.jpg',
     '{"mimetype":"image/jpeg","size":1000}'),
    ('member-ids', '88888888-8888-4888-8888-888888888889/seed/liveness_selfie.jpg',
     '{"mimetype":"image/jpeg","size":1000}'),
    ('member-ids', '88888888-8888-4888-8888-888888888890/seed/id_front.jpg',
     '{"mimetype":"image/jpeg","size":1000}'),
    ('member-ids', '88888888-8888-4888-8888-888888888890/seed/id_back.jpg',
     '{"mimetype":"image/jpeg","size":1000}'),
    ('member-ids', '88888888-8888-4888-8888-888888888890/seed/liveness_selfie.jpg',
     '{"mimetype":"image/jpeg","size":1000}');

set local role service_role;
select lives_ok(
    $$select public.service_seed_demo_pending_registration(
        '66666666-6666-6666-6666-666666666666',
        '88888888-8888-4888-8888-888888888889',
        'Pending One', 'pending-one@test.local', '+251988888889',
        '99999999-9999-4999-8999-999999999991',
        '[
          {"doc_type":"id_front","storage_path":"88888888-8888-4888-8888-888888888889/seed/id_front.jpg","sha256":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","size_bytes":1000},
          {"doc_type":"id_back","storage_path":"88888888-8888-4888-8888-888888888889/seed/id_back.jpg","sha256":"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb","size_bytes":1000},
          {"doc_type":"liveness_selfie","storage_path":"88888888-8888-4888-8888-888888888889/seed/liveness_selfie.jpg","sha256":"cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc","size_bytes":1000}
        ]'::jsonb
    )$$,
    'demo pending registration seed succeeds with placeholder JPEGs'
);
select lives_ok(
    $$select public.service_seed_demo_pending_registration(
        '66666666-6666-6666-6666-666666666666',
        '88888888-8888-4888-8888-888888888890',
        'Pending Two', 'pending-two@test.local', '+251988888890',
        '99999999-9999-4999-8999-999999999992',
        '[
          {"doc_type":"id_front","storage_path":"88888888-8888-4888-8888-888888888890/seed/id_front.jpg","sha256":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","size_bytes":1000},
          {"doc_type":"id_back","storage_path":"88888888-8888-4888-8888-888888888890/seed/id_back.jpg","sha256":"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb","size_bytes":1000},
          {"doc_type":"liveness_selfie","storage_path":"88888888-8888-4888-8888-888888888890/seed/liveness_selfie.jpg","sha256":"cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc","size_bytes":1000}
        ]'::jsonb
    )$$,
    'second pending registration seeds for whole-decision coverage'
);
reset role;

-- Reviewer queue and per-document rejection with member-visible reason.
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888881', true
);
select is(
    (select count(*)::integer from jsonb_array_elements(
        public.get_review_queue('registrations', 0) -> 'items'
    ) as item
     where item ->> 'id' in (
         '99999999-9999-4999-8999-999999999991',
         '99999999-9999-4999-8999-999999999992'
     )),
    2,
    'reviewer sees both pending registrations in the queue'
);
select set_config(
    'test.doc_front',
    (select doc ->> 'id'
     from jsonb_array_elements(
         public.get_kyc_submission_detail(
             '99999999-9999-4999-8999-999999999991'
         ) -> 'documents'
     ) as doc
     where doc ->> 'doc_type' = 'id_front'),
    true
);
select set_config(
    'test.reject_status',
    public.review_document(
        current_setting('test.doc_front')::uuid,
        'rejected', 'Front photo is blurry'
    ) ->> 'status',
    true
);
select is(
    current_setting('test.reject_status'), 'rejected',
    'reviewer rejects a document with a reason'
);
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888889', true
);
select is(
    public.get_my_kyc_status() -> 'submission' ->> 'status',
    'needs_changes',
    'member sees needs_changes after a document rejection'
);
select is(
    public.get_my_kyc_status() -> 'submission' ->> 'decision_reason',
    'Front photo is blurry',
    'member sees the decision reason'
);
select is(
    (select doc ->> 'reject_reason'
     from jsonb_array_elements(
         public.get_my_kyc_status() -> 'documents'
     ) as doc
     where doc ->> 'doc_type' = 'id_front'),
    'Front photo is blurry',
    'member sees the per-document rejection reason'
);
select throws_like(
    format(
        'select public.resubmit_registration(%L::uuid, %L::uuid)',
        '99999999-9999-4999-8999-999999999991',
        'a1000000-0000-4000-8000-000000000001'
    ),
    'validation_failed: replace every rejected document first%',
    'resubmission is blocked until the rejected document is replaced'
);
reset role;

-- Member replaces the rejected document and resubmits as version 2.
insert into public.kyc_documents (
    submission_id, member_id, doc_type, storage_path, sha256, size_bytes,
    status, created_at
) values (
    '99999999-9999-4999-8999-999999999991',
    '88888888-8888-4888-8888-888888888889',
    'id_front',
    '88888888-8888-4888-8888-888888888889/seed/id_front_replacement.jpg',
    repeat('d', 64), 1000, 'pending', now() + interval '1 minute'
);
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888889', true
);
select set_config(
    'test.resubmit_status',
    public.resubmit_registration(
        '99999999-9999-4999-8999-999999999991',
        'a1000000-0000-4000-8000-000000000001'
    ) ->> 'status',
    true
);
select set_config(
    'test.resubmit_version',
    public.resubmit_registration(
        '99999999-9999-4999-8999-999999999991',
        'a1000000-0000-4000-8000-000000000001'
    ) ->> 'version',
    true
);
select is(
    current_setting('test.resubmit_status'), 'submitted',
    'member can resubmit after replacing the rejected document'
);
select is(
    current_setting('test.resubmit_version'), '2',
    'resubmission advances the visible submission version'
);
reset role;

-- Reviewer sees version 2 and only the latest replacement documents.
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888881', true
);
select is(
    (select item ->> 'version'
     from jsonb_array_elements(
         public.get_review_queue('registrations', 0) -> 'items'
     ) as item
     where item ->> 'id' = '99999999-9999-4999-8999-999999999991'),
    '2',
    'reviewer queue shows the resubmission version'
);
select set_config(
    'test.doc_front_v2',
    (select doc ->> 'id'
     from jsonb_array_elements(
         public.get_kyc_submission_detail(
             '99999999-9999-4999-8999-999999999991'
         ) -> 'documents'
     ) as doc where doc ->> 'doc_type' = 'id_front'),
    true
);
select set_config(
    'test.doc_back_v2',
    (select doc ->> 'id'
     from jsonb_array_elements(
         public.get_kyc_submission_detail(
             '99999999-9999-4999-8999-999999999991'
         ) -> 'documents'
     ) as doc where doc ->> 'doc_type' = 'id_back'),
    true
);
select set_config(
    'test.doc_selfie_v2',
    (select doc ->> 'id'
     from jsonb_array_elements(
         public.get_kyc_submission_detail(
             '99999999-9999-4999-8999-999999999991'
         ) -> 'documents'
     ) as doc where doc ->> 'doc_type' = 'liveness_selfie'),
    true
);
select set_config('test.approve_front',
    public.review_document(current_setting('test.doc_front_v2')::uuid,
        'approved', null) ->> 'status', true);
select set_config('test.approve_back',
    public.review_document(current_setting('test.doc_back_v2')::uuid,
        'approved', null) ->> 'status', true);
select set_config('test.approve_selfie',
    public.review_document(current_setting('test.doc_selfie_v2')::uuid,
        'approved', null) ->> 'status', true);
select is(current_setting('test.approve_front'), 'approved',
    'replacement front document can be approved');
select is(current_setting('test.approve_back'), 'approved',
    'back document can be approved');
select is(current_setting('test.approve_selfie'), 'approved',
    'liveness document can be approved');
select set_config(
    'test.registration_status',
    public.decide_registration(
        '99999999-9999-4999-8999-999999999991',
        'approve', 'All documents verified', null
    ) ->> 'status',
    true
);
select is(current_setting('test.registration_status'), 'approved',
    'reviewer can approve the whole registration after all documents pass');
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888889', true
);
select is(
    public.get_my_kyc_status() -> 'submission' ->> 'status',
    'approved',
    'approved member sees the final approval decision'
);
select is(
    public.get_my_kyc_status() ->> 'member_status', 'verified',
    'approved registration marks the member verified'
);
reset role;

-- Whole-registration rejection is member-visible.
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888881', true
);
select set_config(
    'test.second_reject',
    public.decide_registration(
        '99999999-9999-4999-8999-999999999992',
        'reject', 'Duplicate registration', null
    ) ->> 'status',
    true
);
select is(current_setting('test.second_reject'), 'rejected',
    'reviewer can reject the whole registration with a reason');
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888890', true
);
select is(
    public.get_my_kyc_status() ->> 'member_status', 'rejected',
    'rejected member sees rejected status'
);
select is(
    public.get_my_kyc_status() -> 'submission' ->> 'decision_reason',
    'Duplicate registration',
    'rejected member sees the decision reason'
);
reset role;

-- A rejected/closed pending registration can be recreated as a fresh version.
set local role service_role;
select lives_ok(
    $$select public.service_seed_demo_pending_registration(
        '66666666-6666-6666-6666-666666666666',
        '88888888-8888-4888-8888-888888888890',
        'Pending Two', 'pending-two@test.local', '+251988888890',
        '99999999-9999-4999-8999-999999999993',
        '[
          {"doc_type":"id_front","storage_path":"88888888-8888-4888-8888-888888888890/seed/id_front.jpg","sha256":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","size_bytes":1000},
          {"doc_type":"id_back","storage_path":"88888888-8888-4888-8888-888888888890/seed/id_back.jpg","sha256":"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb","size_bytes":1000},
          {"doc_type":"liveness_selfie","storage_path":"88888888-8888-4888-8888-888888888890/seed/liveness_selfie.jpg","sha256":"cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc","size_bytes":1000}
        ]'::jsonb
    )$$,
    'pending demo registration can be re-created after a whole rejection'
);
select is(
    (select status::text from public.kyc_submissions
     where id = '99999999-9999-4999-8999-999999999993'),
    'submitted',
    're-created pending registration starts in the submitted queue'
);
select is(
    (select version from public.kyc_submissions
     where id = '99999999-9999-4999-8999-999999999993'),
    2,
    're-created pending registration advances the member version'
);
reset role;

-- Staff task assignment, queue counts, idempotency and status flow.
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true
);
select set_config(
    'test.task_one',
    public.admin_assign_staff_task(
        '88888888-8888-4888-8888-888888888882', 'kyc_follow_up',
        'Call pending member', 'Confirm replacement documents', 'high',
        'b1000000-0000-4000-8000-000000000001'
    ) ->> 'id',
    true
);
select is(
    public.admin_assign_staff_task(
        '88888888-8888-4888-8888-888888888882', 'kyc_follow_up',
        'Call pending member', 'Confirm replacement documents', 'high',
        'b1000000-0000-4000-8000-000000000001'
    ) ->> 'id',
    current_setting('test.task_one'),
    'task assignment is idempotent on the same key'
);
select throws_like(
    $$select public.admin_assign_staff_task(
        '88888888-8888-4888-8888-888888888884', 'general',
        'Cashier task', null, 'normal',
        'b1000000-0000-4000-8000-000000000002')$$,
    'validation_failed%',
    'tasks cannot be assigned to operational roles without task queues'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888882', true
);
select is(
    public.list_my_staff_tasks() -> 'total',
    '1'::jsonb,
    'support assignee sees the assigned task'
);
select is(
    public.list_my_staff_tasks() -> 'queue_counts' ->> 'kyc_follow_up',
    '1',
    'support queue counts include the assigned task'
);
select is(
    public.update_my_staff_task(
        current_setting('test.task_one')::uuid, 'in_progress'
    ) ->> 'status',
    'in_progress',
    'support can start an assigned task'
);
select is(
    public.update_my_staff_task(
        current_setting('test.task_one')::uuid, 'done'
    ) ->> 'status',
    'done',
    'support can complete an assigned task'
);
select is(
    public.list_my_staff_tasks() -> 'queue_counts' ->> 'kyc_follow_up',
    '0',
    'completed tasks no longer count toward the queue badge'
);
select is(
    public.list_my_staff_tasks() -> 'total',
    '1'::jsonb,
    'support task history still includes the completed task'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888883', true
);
select is(
    jsonb_array_length(public.list_my_staff_tasks() -> 'items'),
    0,
    'loan officer only sees their own assigned tasks'
);
reset role;

select ok(
    (select count(*) from public.notifications
     where user_id = '88888888-8888-4888-8888-888888888882'
       and kind = 'staff.task_assigned') = 1,
    'task assignment notifies the assignee'
);
select ok(
    (select count(*) from public.audit_log
     where action = 'staff.task_assigned'
       and entity_id = current_setting('test.task_one')) = 1,
    'task assignment writes an audit row'
);
select ok(
    (select count(*) from public.audit_log
     where action = 'staff.task_status_changed'
       and entity_id = current_setting('test.task_one')) = 2,
    'task status changes write audit rows'
);

-- Cross-role RPC refusals.
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888881', true
);
select throws_like(
    $$select public.confirm_share_purchase(
        gen_random_uuid(), 100, 'REF', gen_random_uuid())$$,
    'forbidden%',
    'registration reviewer cannot confirm share purchases'
);
select throws_like(
    $$select public.list_cash_ledger(10)$$,
    'forbidden%',
    'registration reviewer cannot read the cash ledger'
);
select throws_like(
    $$select public.list_my_staff_tasks()$$,
    'forbidden%',
    'registration reviewer cannot open the task queue'
);
select throws_like(
    $$select public.list_staff()$$,
    'forbidden%',
    'registration reviewer cannot list staff accounts'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888882', true
);
select throws_like(
    $$select public.get_review_queue('registrations', 0)$$,
    'forbidden%',
    'support cannot read the registration review queue'
);
select throws_like(
    $$select public.admin_assign_staff_task(
        '88888888-8888-4888-8888-888888888882', 'general',
        'Self assignment', null, 'normal', gen_random_uuid())$$,
    'forbidden%',
    'support cannot assign staff tasks'
);
select throws_like(
    $$select public.check_balances()$$,
    'forbidden%',
    'support cannot run balance checks'
);
select throws_like(
    $$select public.list_cash_ledger(10)$$,
    'forbidden%',
    'support cannot read the cash ledger'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888884', true
);
select is(
    jsonb_typeof(public.list_pending_requests()),
    'object',
    'cashier can list pending purchase requests'
);
select throws_like(
    $$select public.review_document(gen_random_uuid(), 'approved', null)$$,
    'forbidden%',
    'cashier cannot review KYC documents'
);
select throws_like(
    $$select public.admin_assign_staff_task(
        '88888888-8888-4888-8888-888888888882', 'general',
        'Cashier assignment', null, 'normal', gen_random_uuid())$$,
    'forbidden%',
    'cashier cannot assign staff tasks'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888885', true
);
select throws_like(
    $$select public.list_pending_requests()$$,
    'forbidden%',
    'accountant cannot confirm or list purchase requests'
);
select lives_ok(
    $$select public.check_balances()$$,
    'accountant can run balance checks'
);
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888886', true
);
select lives_ok(
    $$select public.list_cash_ledger(10)$$,
    'finance manager can read the cash ledger'
);
reset role;

set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true
);
select throws_like(
    $$select public.get_review_queue('registrations', 0)$$,
    'forbidden%',
    'ordinary members cannot access staff review screens'
);
select throws_like(
    $$select public.check_balances()$$,
    'forbidden%',
    'ordinary members cannot run staff balance checks'
);
reset role;

-- Disabled staff are blocked even with a valid member/token identity.
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '88888888-8888-4888-8888-888888888887', true
);
select is(
    public.get_my_profile() ->> 'staff_active', 'false',
    'disabled reviewer profile reports inactive staff status'
);
select throws_like(
    $$select public.get_review_queue('registrations', 0)$$,
    'forbidden%',
    'disabled reviewer is refused staff review access'
);
reset role;

-- Admin still has staff listing, member search and task administration.
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true
);
select ok(
    (select count(*) from public.list_staff()) > 0,
    'admin can list staff accounts with sign-in fields'
);
select ok(
    (select count(*)::integer from jsonb_array_elements(
        public.admin_search_members('pending-one', 10) -> 'items'
    ) as item where item ->> 'email' = 'pending-one@test.local') = 1,
    'admin member search finds pending members'
);
reset role;

select is(
    (select count(*)::integer from public.check_balances_internal()),
    0,
    'check_balances_internal stays balanced after all role workflows'
);

select * from finish();
rollback;
