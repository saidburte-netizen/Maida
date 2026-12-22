begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Anonymous can only execute the pre-login app requirements gate; it cannot
-- call any other public function or read any public table.
select is(
    (
        select string_agg(p.proname, ',' order by p.proname)
        from pg_proc as p
        join pg_namespace as n on n.oid = p.pronamespace
        where n.nspname = 'public'
          and has_function_privilege('anon', p.oid, 'EXECUTE')
    ),
    'get_app_requirements',
    'anon can execute only the pre-login app requirements function'
);
select is(
    (
        select count(*)::integer
        from pg_class as c
        join pg_namespace as n on n.oid = c.relnamespace
        where n.nspname = 'public'
          and c.relkind in ('r', 'p', 'v', 'm')
          and has_table_privilege('anon', c.oid, 'SELECT')
    ),
    0,
    'anon cannot read any public relation'
);

-- Internal helpers stay non-callable by clients.
select ok(
    not has_function_privilege(
        'authenticated',
        'public.apply_state_change(uuid,text,text,text,jsonb,jsonb,uuid,text,jsonb)',
        'EXECUTE'
    ),
    'authenticated cannot execute the state finalizer'
);
select ok(
    not has_function_privilege('authenticated', 'public.check_balances_internal()', 'EXECUTE'),
    'authenticated cannot execute the raw balance check'
);
select ok(
    not has_function_privilege('authenticated', 'public.smoke_check()', 'EXECUTE'),
    'authenticated cannot execute the smoke check'
);

-- Every append-only table has both update and delete guards.
select is(
    (
        select count(*)::integer
        from pg_trigger as t
        join pg_class as c on c.oid = t.tgrelid
        join pg_namespace as n on n.oid = c.relnamespace
        where n.nspname = 'public'
          and not t.tgisinternal
          and c.relname in ('share_ledger', 'cash_ledger', 'audit_log', 'share_snapshots')
          and t.tgname like '%_block_%'
    ),
    8,
    'all four append-only tables block update and delete'
);

-- Invariants and health are clean on a freshly migrated database.
select is(
    (select count(*)::integer from public.check_balances_internal()),
    0,
    'fresh database has no invariant failures'
);
set local role service_role;
select is(
    public.smoke_check() ->> 'healthy',
    'true',
    'service-role smoke check is healthy'
);
reset role;

select * from finish();
rollback;
