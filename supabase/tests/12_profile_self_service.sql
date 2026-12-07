begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

set local role anon;
select throws_like(
    $$select public.update_my_profile('Other User', 'other@test.local', 'Town', 'Tester')$$,
    'permission denied%',
    'anonymous callers cannot update a profile'
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    public.update_my_profile(
        'Updated Member',
        'updated@test.local',
        'Updated Town',
        'Updated Occupation'
    ) ->> 'full_name',
    'Updated Member',
    'member can update their own editable profile fields'
);
select is(
    public.get_my_profile() ->> 'status',
    'verified',
    'profile update does not modify member verification status'
);
select is(
    public.update_my_profile(
        'Another Updated Member',
        'UPDATED@TEST.LOCAL',
        'Updated Town',
        'Updated Occupation'
    ) ->> 'email',
    'updated@test.local',
    'profile email is normalized'
);
select throws_like(
    $$select public.update_my_profile('', 'updated@test.local', 'Town', 'Tester')$$,
    'validation_failed%',
    'invalid profile fields are rejected'
);

reset role;

select * from finish();
rollback;
