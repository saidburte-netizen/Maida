begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

select ok(
    not has_table_privilege(
        'authenticated',
        'public.account_deletion_requests',
        'SELECT'
    ),
    'authenticated cannot read the request table directly'
);
select ok(
    not has_table_privilege(
        'authenticated',
        'public.account_deletion_requests',
        'INSERT'
    ),
    'authenticated cannot insert requests directly'
);

set local role anon;
select throws_like(
    $$select public.request_account_deletion()$$,
    'permission denied%',
    'anonymous callers cannot request account deletion'
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    public.request_account_deletion() ->> 'status',
    'pending',
    'member can create a deletion request'
);
select is(
    public.request_account_deletion() ->> 'id',
    public.request_account_deletion() ->> 'id',
    'repeated request returns the same open request'
);
select is(
    jsonb_array_length(public.list_my_account_deletion_requests() -> 'items'),
    1,
    'member sees their own request status'
);
select throws_like(
    $$select public.list_account_deletion_requests()$$,
    'forbidden%',
    'member cannot list the staff deletion queue'
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

select is(
    jsonb_array_length(public.list_account_deletion_requests() -> 'items'),
    1,
    'secretary can list the staff deletion queue'
);
select throws_like(
    $$select public.review_account_deletion_request(
        (
            (public.list_account_deletion_requests() -> 'items' -> 0 ->> 'id')::uuid
        ),
        'completed'
    )$$,
    'conflict%',
    'request cannot skip the processing step'
);
select is(
    public.review_account_deletion_request(
        (
            (public.list_account_deletion_requests() -> 'items' -> 0 ->> 'id')::uuid
        ),
        'processing'
    ) ->> 'status',
    'processing',
    'secretary can mark a request as processing'
);
select is(
    public.review_account_deletion_request(
        (
            (public.list_account_deletion_requests() -> 'items' -> 0 ->> 'id')::uuid
        ),
        'completed'
    ) ->> 'status',
    'completed',
    'secretary can record completed handling'
);

select is(
    public.request_account_deletion() ->> 'status',
    'pending',
    'staff user can request deletion for their own account'
);
select throws_like(
    $$select public.review_account_deletion_request(
        (public.request_account_deletion() ->> 'id')::uuid,
        'processing'
    )$$,
    'forbidden%',
    'staff cannot review their own deletion request'
);
reset role;

select * from finish();
rollback;
