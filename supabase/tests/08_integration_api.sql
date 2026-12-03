begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(12);

select ok(
    to_regprocedure('public.get_members_for_api(timestamptz,uuid,integer)') is not null,
    'member sync read model exists'
);
select ok(
    to_regprocedure('public.get_share_ledger_for_api(bigint,integer)') is not null,
    'share ledger read model exists'
);
select ok(
    to_regprocedure('public.get_cash_ledger_for_api(bigint,integer)') is not null,
    'cash ledger read model exists'
);

select ok(
    not has_function_privilege(
        'authenticated',
        'public.get_members_for_api(timestamptz,uuid,integer)',
        'EXECUTE'
    ),
    'members read model is not client-callable'
);
select ok(
    not has_function_privilege(
        'authenticated',
        'public.get_share_ledger_for_api(bigint,integer)',
        'EXECUTE'
    ),
    'share ledger read model is not client-callable'
);
select ok(
    not has_function_privilege(
        'authenticated',
        'public.get_cash_ledger_for_api(bigint,integer)',
        'EXECUTE'
    ),
    'cash ledger read model is not client-callable'
);

select is(
    jsonb_typeof(public.get_members_for_api() -> 'items'),
    'array',
    'member sync returns an items array'
);
select is(
    (select count(*)::integer from jsonb_array_elements(public.get_members_for_api() -> 'items')),
    (select count(*)::integer from public.members),
    'member sync includes every member'
);
select is(
    (
        select (item ->> 'member_no') ~ '^MD-[0-9]+$'
        from jsonb_array_elements(public.get_members_for_api() -> 'items') as item
        limit 1
    ),
    true,
    'member sync uses sequence-backed member numbers'
);
select is(
    (
        select (item ->> 'current_share_value') ~ '^[0-9]+\.[0-9]{2}$'
        from jsonb_array_elements(public.get_members_for_api() -> 'items') as item
        limit 1
    ),
    true,
    'member sync formats money to two decimals'
);
select is(
    jsonb_typeof(public.get_share_ledger_for_api() -> 'items'),
    'array',
    'share ledger sync returns an items array'
);
select is(
    jsonb_typeof(public.get_cash_ledger_for_api() -> 'items'),
    'array',
    'cash ledger sync returns an items array'
);

select * from finish();
rollback;
