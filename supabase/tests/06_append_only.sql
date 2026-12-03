begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

insert into public.share_ledger (
    member_id, kind, shares, price_per_share, amount, idempotency_key
)
values (
    '11111111-1111-1111-1111-111111111111',
    'issue', 1, 100.00, 100.00, gen_random_uuid()
);

insert into public.cash_ledger (
    direction, category, amount, idempotency_key
)
values ('in', 'income', 100.00, gen_random_uuid());

insert into public.audit_log (actor, action, entity)
values ('11111111-1111-1111-1111-111111111111', 'test', 'test');

select throws_ok(
    $$update public.share_ledger set shares = shares where id = (select min(id) from public.share_ledger)$$,
    'P0001',
    'forbidden: share_ledger is append-only',
    'share_ledger UPDATE is blocked for superuser'
);
select throws_ok(
    $$delete from public.share_ledger where id = (select min(id) from public.share_ledger)$$,
    'P0001',
    'forbidden: share_ledger is append-only',
    'share_ledger DELETE is blocked for superuser'
);
select throws_ok(
    $$update public.cash_ledger set amount = amount where id = (select min(id) from public.cash_ledger)$$,
    'P0001',
    'forbidden: cash_ledger is append-only',
    'cash_ledger UPDATE is blocked for superuser'
);
select throws_ok(
    $$delete from public.cash_ledger where id = (select min(id) from public.cash_ledger)$$,
    'P0001',
    'forbidden: cash_ledger is append-only',
    'cash_ledger DELETE is blocked for superuser'
);
select throws_ok(
    $$update public.share_snapshots set version = version where id = (select min(id) from public.share_snapshots)$$,
    'P0001',
    'forbidden: share_snapshots is append-only',
    'share_snapshots UPDATE is blocked for superuser'
);
select throws_ok(
    $$delete from public.share_snapshots where id = (select min(id) from public.share_snapshots)$$,
    'P0001',
    'forbidden: share_snapshots is append-only',
    'share_snapshots DELETE is blocked for superuser'
);
select throws_ok(
    $$update public.audit_log set action = action where id = (select min(id) from public.audit_log)$$,
    'P0001',
    'forbidden: audit_log is append-only',
    'audit_log UPDATE is blocked for superuser'
);
select throws_ok(
    $$delete from public.audit_log where id = (select min(id) from public.audit_log)$$,
    'P0001',
    'forbidden: audit_log is append-only',
    'audit_log DELETE is blocked for superuser'
);

set local role service_role;

select throws_ok(
    $$update public.share_ledger set shares = shares where id = (select min(id) from public.share_ledger)$$,
    'P0001',
    'forbidden: share_ledger is append-only',
    'share_ledger UPDATE is blocked for service_role'
);
select throws_ok(
    $$delete from public.share_ledger where id = (select min(id) from public.share_ledger)$$,
    'P0001',
    'forbidden: share_ledger is append-only',
    'share_ledger DELETE is blocked for service_role'
);
select throws_ok(
    $$update public.cash_ledger set amount = amount where id = (select min(id) from public.cash_ledger)$$,
    'P0001',
    'forbidden: cash_ledger is append-only',
    'cash_ledger UPDATE is blocked for service_role'
);
select throws_ok(
    $$delete from public.cash_ledger where id = (select min(id) from public.cash_ledger)$$,
    'P0001',
    'forbidden: cash_ledger is append-only',
    'cash_ledger DELETE is blocked for service_role'
);
select throws_ok(
    $$update public.share_snapshots set version = version where id = (select min(id) from public.share_snapshots)$$,
    'P0001',
    'forbidden: share_snapshots is append-only',
    'share_snapshots UPDATE is blocked for service_role'
);
select throws_ok(
    $$delete from public.share_snapshots where id = (select min(id) from public.share_snapshots)$$,
    'P0001',
    'forbidden: share_snapshots is append-only',
    'share_snapshots DELETE is blocked for service_role'
);
select throws_ok(
    $$update public.audit_log set action = action where id = (select min(id) from public.audit_log)$$,
    'P0001',
    'forbidden: audit_log is append-only',
    'audit_log UPDATE is blocked for service_role'
);
select throws_ok(
    $$delete from public.audit_log where id = (select min(id) from public.audit_log)$$,
    'P0001',
    'forbidden: audit_log is append-only',
    'audit_log DELETE is blocked for service_role'
);

reset role;

select * from finish();
rollback;
