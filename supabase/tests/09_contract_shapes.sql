begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Aggregate reads require a verified member; use Member One for the whole file.
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    (
        select jsonb_agg(k order by k)
        from jsonb_object_keys(public.get_share_state()) as k
    ),
    '["as_of","authorized_shares","currency","current_share_value","offer_price",
      "policy","pooled_cash","remaining_shares","remaining_value","sold_shares",
      "sold_value","version"]'::jsonb,
    'get_share_state exposes exactly the v1 keys'
);

select is(
    jsonb_typeof(public.get_share_state() -> 'sold_shares'),
    'number',
    'sold_shares is a JSON number'
);
select is(
    jsonb_typeof(public.get_share_state() -> 'offer_price'),
    'string',
    'offer_price is a JSON string'
);
select ok(
    (public.get_share_state() ->> 'offer_price') ~ '^-?[0-9]+\.[0-9]{2}$',
    'money is formatted with two decimals'
);
select ok(
    (public.get_share_state() ->> 'as_of') ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3}Z$',
    'as_of is ISO-8601 UTC with milliseconds'
);
select is(
    public.get_share_state() -> 'policy' ->> 'code',
    'nav_v1',
    'policy code is nav_v1'
);
select is(
    (public.get_share_state() -> 'policy' ->> 'version')::integer,
    1,
    'policy version is an integer'
);

select is(
    jsonb_typeof(public.get_share_history(10, null) -> 'items'),
    'array',
    'get_share_history returns an items array'
);
select is(
    (
        select jsonb_agg(k order by k)
        from jsonb_object_keys(public.get_share_history(10, null) -> 'items' -> 0) as k
    ),
    '["as_of","authorized_shares","current_share_value","net_other_assets",
      "offer_price","policy","pooled_cash","remaining_shares","remaining_value",
      "sold_shares","sold_value","version"]'::jsonb,
    'share history item keys are stable'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    (
        select jsonb_agg(k order by k)
        from jsonb_object_keys(public.get_my_profile()) as k
    ),
    '["created_at","email","external_id","full_name","id","id_photo_path",
      "member_no","occupation","phone","referrer_member_no","roles","status",
      "town","updated_at"]'::jsonb,
    'get_my_profile exposes the v1 keys'
);

select is(
    public.request_share_purchase(
        1, 'd0000000-0000-0000-0000-000000000001'::uuid
    ) ->> 'kind',
    'purchase',
    'purchase response identifies the request kind'
);

select is(
    (
        select jsonb_agg(k order by k)
        from jsonb_object_keys(
            public.request_share_purchase(
                1, 'd0000000-0000-0000-0000-000000000001'::uuid
            )
        ) as k
    ),
    '["amount","created_at","kind","price_per_share","request_id","shares","status"]'::jsonb,
    'request_share_purchase response keys are stable'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

select is(
    public.confirm_share_purchase(
        (
            select id from public.share_requests
            where idempotency_key = 'd0000000-0000-0000-0000-000000000001'
        ),
        100.00,
        'CONTRACT-REF',
        'd0000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'status',
    'confirmed',
    'confirmation response status is contract-stable'
);

reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

select is(
    (public.get_share_state() ->> 'sold_shares')::bigint,
    1::bigint,
    'state reflects the confirmed contract-test purchase'
);

select * from finish();
rollback;
