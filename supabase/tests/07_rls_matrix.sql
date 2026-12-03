begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Seed one confirmed purchase so every selectable table has a row.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select public.request_share_purchase(
    1, 'c0000000-0000-0000-0000-000000000001'::uuid
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select public.confirm_share_purchase(
    (
        select id from public.share_requests
        where idempotency_key = 'c0000000-0000-0000-0000-000000000001'
    ),
    100.00,
    'RLS-REF',
    'c0000000-0000-0000-0000-000000000002'::uuid
);
reset role;

-- Table-level privileges: no authenticated writes to balance tables.
select ok(
    not has_table_privilege('authenticated', 'public.share_ledger', 'INSERT'),
    'authenticated has no INSERT on share_ledger'
);
select ok(
    not has_table_privilege('authenticated', 'public.share_ledger', 'UPDATE'),
    'authenticated has no UPDATE on share_ledger'
);
select ok(
    not has_table_privilege('authenticated', 'public.share_ledger', 'DELETE'),
    'authenticated has no DELETE on share_ledger'
);
select ok(
    not has_table_privilege('authenticated', 'public.share_state', 'UPDATE'),
    'authenticated has no UPDATE on share_state'
);
select ok(
    not has_table_privilege('authenticated', 'public.approvals', 'INSERT'),
    'authenticated has no INSERT on approvals'
);
select ok(
    not has_table_privilege('authenticated', 'public.api_clients', 'SELECT'),
    'authenticated cannot read api_clients'
);
select ok(
    not has_table_privilege('anon', 'public.share_state', 'SELECT'),
    'anon cannot read share_state directly'
);

-- Members see only their own rows.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is((select count(*)::integer from public.members), 1, 'member sees own member row only');
select is((select count(*)::integer from public.share_ledger), 1, 'member sees own ledger rows only');
select is((select count(*)::integer from public.member_holdings), 1, 'member sees own holdings only');
select is((select count(*)::integer from public.share_requests), 1, 'member sees own requests only');
select is((select count(*)::integer from public.audit_log), 0, 'member cannot read audit log');
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111112', true);
select is((select count(*)::integer from public.members), 1, 'second member sees only themselves');
select is((select count(*)::integer from public.share_ledger), 0, 'second member sees no other ledger rows');
select is((select count(*)::integer from public.member_holdings), 0, 'second member sees no other holdings');
reset role;

-- Staff visibility.
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select ok((select count(*)::integer from public.members) >= 7, 'secretary sees member queue');
select is((select count(*)::integer from public.share_ledger), 1, 'secretary sees ledgers');
select is((select count(*)::integer from public.audit_log), 0, 'secretary cannot read audit log');
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '55555555-5555-5555-5555-555555555555', true);
select is((select count(*)::integer from public.share_ledger), 1, 'control committee can read ledgers');
select ok((select count(*)::integer from public.audit_log) > 0, 'control committee can read audit log');
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '44444444-4444-4444-4444-444444444444', true);
select ok((select count(*)::integer from public.audit_log) > 0, 'board chair can read audit log');
reset role;

-- Direct writes fail even when RLS would otherwise allow a read.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select throws_like(
    $$update public.member_holdings set shares = 0
      where member_id = '11111111-1111-1111-1111-111111111111'$$,
    'permission denied%',
    'authenticated cannot update holdings directly'
);
select throws_like(
    $$insert into public.share_ledger (
        member_id, kind, shares, price_per_share, amount, idempotency_key
      ) values (
        '11111111-1111-1111-1111-111111111111', 'issue', 1, 100, 100, gen_random_uuid()
      )$$,
    'permission denied%',
    'authenticated cannot insert ledger rows directly'
);
select throws_like(
    $$delete from public.audit_log$$,
    'permission denied%',
    'authenticated cannot delete audit rows'
);

reset role;

-- Anonymous has no access to any RPC or table.
set local role anon;
select throws_like(
    $$select public.get_share_state()$$,
    'permission denied%',
    'anon cannot call get_share_state'
);
select throws_like(
    $$select public.get_share_history(10, null)$$,
    'permission denied%',
    'anon cannot call get_share_history'
);
select throws_like(
    $$select count(*) from public.share_state$$,
    'permission denied%',
    'anon cannot read share_state directly'
);
reset role;

-- Service role bypasses RLS for trusted integrations.
set local role service_role;
select is((select count(*)::integer from public.share_ledger), 1, 'service role reads all ledgers');
reset role;

select * from finish();
rollback;
