begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(16);

-- Verification requires an approved KYC submission (guard trigger).
-- Reuse member two as a pending application.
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
    'forbidden: KYC approval is required before verification',
    'review_member refuses verification without an approved KYC submission'
);

reset role;
-- The resubmission guard trigger allows this insert only as the member.
select set_config(
    'request.jwt.claim.sub',
    '11111111-1111-1111-1111-111111111112',
    true
);
insert into public.kyc_submissions (member_id, version, status)
values (
    '11111111-1111-1111-1111-111111111112',
    1,
    'approved'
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
    'review_member verifies after an approved KYC submission exists'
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
select is(
    (
        select s ->> 'value'
        from jsonb_array_elements(public.get_admin_settings()) as s
        where s ->> 'key' = 'price_update_hours'
    ),
    '0',
    'admin sees price_update_hours defaulting to live mode (0)'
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
    public.update_setting('price_update_hours', '24'::jsonb) ->> 'changed',
    'true',
    'admin can disable live pricing (24h snapshots)'
);
select is(
    public.update_setting('price_update_hours', '0'::jsonb) ->> 'changed',
    'true',
    'admin can re-enable live pricing (0 = live)'
);
select throws_like(
    $$select public.update_setting('price_update_hours', '169'::jsonb)$$,
    'validation_failed: price update hours must be between 0 and 168',
    'price update hours above 168 are rejected'
);
select throws_like(
    $$select public.update_setting('price_update_hours', '-1'::jsonb)$$,
    'validation_failed: price update hours must be a whole number (0 means live)',
    'negative price update hours are rejected'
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
