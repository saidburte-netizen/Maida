begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(17);

-- ---------------------------------------------------------------------------
-- smoke_check is a service-role health probe.
-- ---------------------------------------------------------------------------
select ok(
    not has_function_privilege('authenticated', 'public.smoke_check()', 'EXECUTE'),
    'authenticated cannot execute smoke_check'
);

set local role service_role;
select is(
    public.smoke_check() ->> 'healthy',
    'true',
    'smoke_check reports healthy on a clean database'
);
reset role;

-- ---------------------------------------------------------------------------
-- Balance checks are restricted to oversight roles.
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select * from public.check_balances()$$,
    'forbidden%',
    'ordinary verified member cannot run check_balances'
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '55555555-5555-5555-5555-555555555555', true);
select is(
    (select count(*)::integer from public.check_balances()),
    0,
    'control committee can run check_balances'
);
reset role;

-- ---------------------------------------------------------------------------
-- complete_registration only runs from draft or rejected.
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true);

select is(
    public.complete_registration(
        'Draft Member',
        'draft@example.com',
        'Addis Ababa',
        'Trader',
        null,
        '77777777-7777-7777-7777-777777777777/id.jpg'
    ) ->> 'status',
    'pending_review',
    'draft member can submit registration'
);

select throws_like(
    $$select public.complete_registration(
        'Draft Member',
        'draft@example.com',
        'Addis Ababa',
        'Trader',
        null,
        '77777777-7777-7777-7777-777777777777/id.jpg'
    )$$,
    'validation_failed%',
    'registration cannot be resubmitted while pending review'
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.complete_registration(
        'Member One',
        'member1@example.com',
        'Addis Ababa',
        'Tester',
        null,
        '11111111-1111-1111-1111-111111111111/id.jpg'
    )$$,
    'validation_failed%',
    'verified member cannot resubmit registration'
);
select throws_like(
    $$select public.complete_registration(
        'Member One',
        'member1@example.com',
        'Addis Ababa',
        'Tester',
        null,
        'someone-else/id.jpg'
    )$$,
    'validation_failed%',
    'id photo must live under the member folder'
);
reset role;

-- ---------------------------------------------------------------------------
-- Cash mismatch is classified precisely.
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select public.request_share_purchase(
    1, 'e0000000-0000-0000-0000-000000000001'::uuid
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = 'e0000000-0000-0000-0000-000000000001'),
        99.00, 'UNDER', 'e0000000-0000-0000-0000-000000000002'::uuid
    )$$,
    'insufficient_cash%',
    'underpayment is insufficient_cash'
);
select throws_like(
    $$select public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = 'e0000000-0000-0000-0000-000000000001'),
        101.00, 'OVER', 'e0000000-0000-0000-0000-000000000003'::uuid
    )$$,
    'validation_failed%',
    'overpayment is validation_failed'
);
select is(
    public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = 'e0000000-0000-0000-0000-000000000001'),
        100.00, 'EXACT', 'e0000000-0000-0000-0000-000000000004'::uuid
    ) ->> 'status',
    'confirmed',
    'exact payment confirms the purchase'
);
select is(
    public.confirm_share_purchase(
        (select id from public.share_requests
         where idempotency_key = 'e0000000-0000-0000-0000-000000000001'),
        100.00, 'EXACT', 'e0000000-0000-0000-0000-000000000004'::uuid
    ) ->> 'price_per_share',
    '100.00',
    'replay exposes the price used'
);
reset role;

-- ---------------------------------------------------------------------------
-- Member idempotency keys are scoped to the member, not shared globally.
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111112', true);
select throws_like(
    $$select public.request_share_purchase(
        1, 'e0000000-0000-0000-0000-000000000001'::uuid
    )$$,
    'forbidden%',
    'another member cannot reuse the idempotency key'
);
reset role;

-- ---------------------------------------------------------------------------
-- Transaction pagination uses (created_at, id) and does not duplicate rows.
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    jsonb_array_length(public.list_my_transactions(1, null) -> 'items'),
    1,
    'first transaction page is limited'
);
select is(
    jsonb_array_length(
        public.list_my_transactions(
            50,
            coalesce(
                (public.list_my_transactions(1, null) -> 'items' -> 0 ->> 'share_ledger_id')::bigint,
                (public.list_my_transactions(1, null) -> 'items' -> 0 ->> 'cash_ledger_id')::bigint
            )
        ) -> 'items'
    ),
    1,
    'cursor page skips the first row'
);
reset role;

-- ---------------------------------------------------------------------------
-- Storage policy for ID review exists and is restricted to secretary/admin.
-- ---------------------------------------------------------------------------
select is(
    (
        select count(*)::integer
        from pg_policies
        where schemaname = 'storage'
          and tablename = 'objects'
          and policyname = 'member_ids_staff_select'
    ),
    1,
    'staff read policy for member-ids exists'
);
select is(
    (
        select qual
        from pg_policies
        where schemaname = 'storage'
          and tablename = 'objects'
          and policyname = 'member_ids_staff_select'
    ) like '%has_any_role%',
    true,
    'staff read policy checks staff roles'
);

select * from finish();
rollback;
