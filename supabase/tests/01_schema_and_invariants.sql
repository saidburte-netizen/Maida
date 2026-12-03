begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(5);

-- Balance checks are role-gated; run them as an administrator.
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);

select is(
    (select count(*)::integer from public.check_balances()),
    0,
    'fresh schema has no invariant failures'
);

select is(
    (select count(*)::integer from public.share_state),
    1,
    'share_state is a singleton'
);

select is(
    (select policy_code from public.share_state where id = 1),
    'nav_v1',
    'launch valuation policy is nav_v1'
);

select is(
    (select count(*)::integer from public.share_snapshots),
    1,
    'initial snapshot exists'
);

select is(
    (public.get_share_state() ->> 'remaining_shares')::bigint,
    (public.get_share_state() ->> 'authorized_shares')::bigint
        - (public.get_share_state() ->> 'sold_shares')::bigint,
    'remaining shares are authorized minus sold'
);

select * from finish();
rollback;
