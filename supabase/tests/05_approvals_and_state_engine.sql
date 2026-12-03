begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(10);

-- The internal state finalizer is never part of the client API.
select ok(
    to_regprocedure(
        'public.apply_state_change(uuid,text,text,text,jsonb,jsonb,uuid,text,jsonb)'
    ) is not null,
    'apply_state_change exists'
);
select ok(
    not has_function_privilege(
        'authenticated',
        'public.apply_state_change(uuid,text,text,text,jsonb,jsonb,uuid,text,jsonb)',
        'EXECUTE'
    ),
    'authenticated cannot execute apply_state_change'
);

select is(
    (select value from public.app_settings where key = 'approval_threshold_etb'),
    '10000.00'::jsonb,
    'approval threshold is configured'
);

-- Fund the SACCO so the outflow can be considered.
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);
select is(
    public.post_cash_entry(
        'deposit', 'in', 20000.00, 'Funding', 
        'f0000000-0000-0000-0000-000000000001'::uuid
    ) ->> 'status',
    'posted',
    'treasurer posts an inflow directly'
);
reset role;

-- Above the threshold the writer only creates an approval.
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);
select is(
    public.post_cash_entry(
        'expense', 'out', 10001.00, 'Large expense',
        'f0000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'status',
    'pending_approval',
    'outflow above threshold is queued'
);
reset role;

select is(
    (
        select count(*)::integer
        from public.cash_ledger
        where idempotency_key = 'f0000000-0000-0000-0000-000000000002'
    ),
    0,
    'no cash ledger row exists before approval'
);
select is(
    (
        select count(*)::integer
        from public.approvals
        where kind = 'cash_outflow' and status = 'pending'
    ),
    1,
    'exactly one cash approval is pending'
);

-- A different board chair approves; approval applies the ledger and state.
set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);
select is(
    public.approve_pending(
        (select id from public.approvals
         where kind = 'cash_outflow' and status = 'pending')
    ) ->> 'status',
    'approved',
    'board chair approves the pending outflow'
);
reset role;

select is(
    (
        select amount
        from public.cash_ledger
        where direction = 'out'
          and category = 'expense'
          and memo = 'Large expense'
    ),
    10001.00::numeric,
    'approval writes the cash ledger row'
);
select is(
    (
        select count(*)::integer
        from public.outbox_events
        where event_type = 'cash.posted'
    ) >= 2,
    true,
    'state changes enqueue outbox events'
);

select * from finish();
rollback;
