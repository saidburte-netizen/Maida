begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(14);

-- Verification now requires an approved identity document from the configured
-- KYC types. Reuse member two as a pending application.
reset role;
update public.members
set status = 'pending_review', reviewed_at = null
where id = '11111111-1111-1111-1111-111111111112';

set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '22222222-2222-2222-2222-222222222222',
    true
);
select throws_like(
    $$select public.review_member(
        '11111111-1111-1111-1111-111111111112',
        'verified',
        'identity checked'
    )$$,
    'validation_failed: an approved identity document is required',
    'review_member refuses verification without an approved identity document'
);

reset role;
insert into public.kyc_documents (
    member_id,
    doc_type,
    storage_path,
    status,
    reviewed_by,
    reviewed_at
)
values (
    '11111111-1111-1111-1111-111111111112',
    'national_id',
    '11111111-1111-1111-1111-111111111112/national_id.jpg',
    'approved',
    '22222222-2222-2222-2222-222222222222',
    now()
);

set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '22222222-2222-2222-2222-222222222222',
    true
);
select lives_ok(
    $$select public.review_member(
        '11111111-1111-1111-1111-111111111112',
        'verified',
        'identity checked'
    )$$,
    'review_member verifies after an approved identity document exists'
);
select is(
    (select status::text from public.members
     where id = '11111111-1111-1111-1111-111111111112'),
    'verified',
    'member becomes verified'
);

-- Admin settings are explicit, allow-listed and audited.
reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '66666666-6666-6666-6666-666666666666',
    true
);
select is(
    jsonb_array_length(public.get_admin_settings()),
    3,
    'admin sees the three allow-listed settings'
);

reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111111',
    true
);
select throws_like(
    $$select public.get_admin_settings()$$,
    'forbidden%',
    'ordinary members cannot read admin settings'
);

reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '33333333-3333-3333-3333-333333333333',
    true
);
select throws_like(
    $$select public.update_setting(
        'approval_threshold_etb',
        '25000.00'::jsonb
    )$$,
    'forbidden%',
    'treasurer cannot change admin settings'
);

reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '66666666-6666-6666-6666-666666666666',
    true
);
select is(
    public.update_setting(
        'approval_threshold_etb',
        '25000.00'::jsonb
    ) ->> 'changed',
    'true',
    'admin can update the approval threshold'
);
select is(
    (
        select (s.value #>> '{}')::numeric
        from public.app_settings as s
        where s.key = 'approval_threshold_etb'
    ),
    25000.00::numeric,
    'approval threshold is stored with two-decimal money precision'
);
select throws_like(
    $$select public.update_setting('offer_price_etb', '999.00'::jsonb)$$,
    'forbidden: setting is not editable',
    'settings outside the allow-list are rejected'
);
select throws_like(
    $$select public.update_setting(
        'approval_threshold_etb',
        '-1.00'::jsonb
    )$$,
    'validation_failed: approval threshold is out of range',
    'negative approval thresholds are rejected'
);
select is(
    public.update_setting(
        'kyc_required_types',
        '["passport"]'::jsonb
    ) ->> 'changed',
    'true',
    'admin can change the accepted identity types'
);

-- The configured KYC list is read by review_member at runtime.
reset role;
update public.members
set status = 'pending_review', reviewed_at = null
where id = '11111111-1111-1111-1111-111111111111';
insert into public.kyc_documents (
    member_id,
    doc_type,
    storage_path,
    status,
    reviewed_by,
    reviewed_at
)
values (
    '11111111-1111-1111-1111-111111111111',
    'national_id',
    '11111111-1111-1111-1111-111111111111/national_id.jpg',
    'approved',
    '22222222-2222-2222-2222-222222222222',
    now()
);

set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '22222222-2222-2222-2222-222222222222',
    true
);
select throws_like(
    $$select public.review_member(
        '11111111-1111-1111-1111-111111111111',
        'verified',
        'national id checked'
    )$$,
    'validation_failed: an approved identity document is required',
    'a nationally approved document is refused when only passport is configured'
);

reset role;
insert into public.kyc_documents (
    member_id,
    doc_type,
    storage_path,
    status,
    reviewed_by,
    reviewed_at
)
values (
    '11111111-1111-1111-1111-111111111111',
    'passport',
    '11111111-1111-1111-1111-111111111111/passport.jpg',
    'approved',
    '22222222-2222-2222-2222-222222222222',
    now()
);

set local role authenticated;
select set_config(
    'request.jwt.claim.sub',
    '22222222-2222-2222-2222-222222222222',
    true
);
select lives_ok(
    $$select public.review_member(
        '11111111-1111-1111-1111-111111111111',
        'verified',
        'passport checked'
    )$$,
    'review_member accepts a configured identity type'
);

reset role;
select ok(
    exists (
        select 1
        from public.audit_log as a
        where a.action = 'setting.updated'
          and a.entity_id = 'approval_threshold_etb'
    ),
    'setting changes are audited'
);

select * from finish();
rollback;
