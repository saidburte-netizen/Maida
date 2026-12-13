begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(7);

-- Members may edit safe contact fields but not roles, status, phone or shares.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select public.update_my_profile(
    'Member One Updated',
    'member.one.updated@test.local',
    'Addis Ababa',
    'Engineer'
);
select is(
    (select full_name from public.members
     where id = '11111111-1111-1111-1111-111111111111'),
    'Member One Updated',
    'member can update their full name'
);
select throws_like(
    $$select public.update_my_profile('Member One Updated', 'not-an-email')$$,
    'validation_failed%',
    'invalid email is rejected'
);
select throws_like(
    $$select * from public.check_pool_balances()$$,
    'forbidden%',
    'ordinary member cannot read pool balances'
);

-- Internal functions stay closed to app roles.
reset role;
select ok(
    not has_function_privilege(
        'anon',
        'public.apply_pool_disbursement_to_ledger()',
        'EXECUTE'
    ),
    'anon cannot execute the pool ledger trigger helper'
);
select ok(
    not has_function_privilege(
        'authenticated',
        'public.apply_pool_disbursement_to_ledger()',
        'EXECUTE'
    ),
    'authenticated cannot execute the pool ledger trigger helper'
);
select ok(
    not has_function_privilege(
        'authenticated',
        'public.check_pool_balances_internal()',
        'EXECUTE'
    ),
    'authenticated cannot execute the raw pool balance check'
);
select ok(
    not has_function_privilege('anon', 'public.list_all_courses()', 'EXECUTE'),
    'anon cannot read the staff course listing'
);

select * from finish();
rollback;
