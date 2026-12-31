begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

-- Realtime request status badges and chat both depend on the trade tables
-- being members of the realtime publication.
reset role;
select ok(
    exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'share_requests'
    ),
    'share_requests is published for realtime'
);
select ok(
    exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'share_request_messages'
    ),
    'share_request_messages is published for realtime'
);

-- Member two doubles as a cashier for reviewer tests; other staff roles are
-- not reviewers unless an admin explicitly grants access.
insert into public.staff_roles (user_id, role)
values ('11111111-1111-1111-1111-111111111112', 'cashier')
on conflict (user_id, role) do nothing;

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '77777777-7777-7777-7777-777777777777', true);
select throws_like(
    $$select public.create_share_request('buy', 1, 'a1000000-0000-0000-0000-000000000001'::uuid)$$,
    'not_verified%',
    'draft member cannot create a share trade request'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.create_share_request('hold', 1, 'a1000000-0000-0000-0000-000000000002'::uuid)$$,
    'validation_failed%',
    'unsupported trade type is refused'
);
select throws_like(
    $$select public.create_share_request('buy', 0, 'a1000000-0000-0000-0000-000000000003'::uuid)$$,
    'validation_failed%',
    'non-positive quantity is refused'
);
select throws_like(
    $$select public.create_share_request('buy', 100001, 'a1000000-0000-0000-0000-000000000004'::uuid)$$,
    'insufficient_remaining_shares%',
    'buy request cannot exceed available shares'
);
select throws_like(
    $$select public.create_share_request('sell', 1, 'a1000000-0000-0000-0000-000000000005'::uuid)$$,
    'insufficient_shares%',
    'sell request cannot exceed shares held'
);

select set_config(
    'test.buy_request_id',
    public.create_share_request(
        'buy', 2, 'a1000000-0000-0000-0000-000000000010'::uuid
    ) ->> 'id',
    true
);
select is(
    public.create_share_request(
        'buy', 2, 'a1000000-0000-0000-0000-000000000010'::uuid
    ) ->> 'id',
    current_setting('test.buy_request_id'),
    'create request is idempotent for the same key'
);
select is(
    (select count(*)::integer from public.share_requests
     where member_id = '11111111-1111-1111-1111-111111111111'),
    1,
    'idempotent retry does not create a second request'
);
select is(
    (
        select row_to_json(r)
        from (
            select type, shares_requested, quoted_price, status, amount
            from public.share_requests
            where id = current_setting('test.buy_request_id')::uuid
        ) as r
    )::jsonb,
    jsonb_build_object(
        'type', 'buy', 'shares_requested', 2, 'quoted_price', 100.00,
        'status', 'open', 'amount', 200.00
    ),
    'new buy request opens at the live price with the estimated amount'
);
select throws_like(
    $$select public.create_share_request('buy', 1, 'a1000000-0000-0000-0000-000000000011'::uuid)$$,
    'conflict%',
    'only one active buy request is allowed per member'
);
select is(
    (select count(*)::integer from public.share_request_messages
     where request_id = current_setting('test.buy_request_id')::uuid
       and is_system),
    1,
    'request creation adds a system chat message'
);
select is(
    (select count(*)::integer from jsonb_array_elements(public.list_my_share_requests() -> 'items')),
    1,
    'member lists their trade request'
);
select is(
    (public.list_my_share_requests() -> 'items' -> 0 ->> 'unread_count'),
    '0',
    'new request has no unread staff messages'
);

-- Non-reviewer staff cannot read or act on the staff inbox.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);
select throws_like(
    $$select public.list_share_trade_requests('open')$$,
    'forbidden%',
    'treasurer cannot open the trade reviewer inbox'
);
select throws_like(
    $$select public.get_share_request_detail(current_setting('test.buy_request_id')::uuid)$$,
    'forbidden%',
    'unassigned non-reviewer cannot read a trade request'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.list_share_trade_requests('open')$$,
    'forbidden%',
    'members cannot list the staff inbox'
);
select throws_like(
    $$select public.take_share_request(current_setting('test.buy_request_id')::uuid)$$,
    'forbidden%',
    'members cannot take a request'
);

-- Cashier is a reviewer and can take the request.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111112', true);
select is(
    public.list_share_trade_requests('open') ->> 'total',
    '1',
    'cashier sees the open trade request'
);
select is(
    public.take_share_request(current_setting('test.buy_request_id')::uuid) ->> 'status',
    'in_review',
    'cashier takes the request into review'
);
select is(
    (select assigned_to::text from public.share_requests
     where id = current_setting('test.buy_request_id')::uuid),
    '11111111-1111-1111-1111-111111111112',
    'taking assigns the request to the reviewer'
);
select throws_like(
    $$select public.assign_share_request(
        current_setting('test.buy_request_id')::uuid,
        '22222222-2222-2222-2222-222222222222'::uuid
    )$$,
    'forbidden%',
    'cashier cannot assign requests to another reviewer'
);

-- Admin can assign to any active staff member, granting reviewer access.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    public.assign_share_request(
        current_setting('test.buy_request_id')::uuid,
        '22222222-2222-2222-2222-222222222222'::uuid
    ) ->> 'assigned_to',
    '22222222-2222-2222-2222-222222222222',
    'admin assigns the request and grants reviewer access'
);
select is(
    public.set_share_trade_reviewer(
        '22222222-2222-2222-2222-222222222222'::uuid, true
    ) ->> 'reviewer',
    'true',
    'admin can explicitly enable reviewer access'
);

-- Member and staff chat, attachments, unread counts and notifications.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.send_share_request_message(
        current_setting('test.buy_request_id')::uuid,
        'bad path',
        '../other/proof.png'
    )$$,
    'validation_failed%',
    'attachment path must be inside the request folder'
);
select is(
    public.send_share_request_message(
        current_setting('test.buy_request_id')::uuid,
        'Payment proof attached',
        current_setting('test.buy_request_id') || '/proof.png'
    ) ->> 'sender_role',
    'member',
    'member sends a chat message with proof'
);
select throws_like(
    $$select public.send_share_request_message(
        current_setting('test.buy_request_id')::uuid,
        ''
    )$$,
    'validation_failed%',
    'empty message without attachment is refused'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select is(
    public.get_share_request_detail(current_setting('test.buy_request_id')::uuid) ->> 'unread_count',
    '1',
    'assigned reviewer sees one unread member message'
);
select is(
    public.list_share_request_messages(
        current_setting('test.buy_request_id')::uuid, true
    ) ->> 'unread_count',
    '0',
    'opening the chat marks member messages read'
);
select is(
    public.send_share_request_message(
        current_setting('test.buy_request_id')::uuid,
        'Please confirm the payment reference.'
    ) ->> 'sender_role',
    'staff',
    'reviewer replies in the request chat'
);

reset role;
select is(
    (select count(*)::integer from public.notifications
     where user_id = '11111111-1111-1111-1111-111111111111'
       and kind = 'share.request_message'
       and data ->> 'request_id' = current_setting('test.buy_request_id')),
    1,
    'staff reply creates an in-app notification for the member'
);
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    (select count(*)::integer from public.list_my_notifications(true, 30)
     where kind = 'share.request_message'),
    1,
    'member notification inbox shows the unread staff reply'
);
select is(
    public.get_share_request_detail(current_setting('test.buy_request_id')::uuid) ->> 'unread_count',
    '1',
    'member has one unread staff reply'
);
select is(
    jsonb_array_length(
        public.list_share_request_messages(
            current_setting('test.buy_request_id')::uuid, true
        ) -> 'items'
    ),
    5,
    'chat history includes system, member and staff messages in order'
);

-- Rate limit applies per sender.
reset role;
update public.app_settings
set value = '1'::jsonb
where key = 'share_message_rate_limit';
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.send_share_request_message(
        current_setting('test.buy_request_id')::uuid,
        'Spam message'
    )$$,
    'rate_limited%',
    'message rate limit stops rapid repeat messages'
);

-- Chat history is append-only.
reset role;
select throws_like(
    $$update public.share_request_messages
      set body = 'edited'
      where body = 'Payment proof attached'$$,
    'forbidden%',
    'chat messages cannot be edited'
);
select throws_like(
    $$delete from public.share_request_messages
      where body = 'Payment proof attached'$$,
    'forbidden%',
    'chat messages cannot be deleted'
);

-- A second member request is used for rejection and closed-chat tests.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111112', true);
select set_config(
    'test.reject_request_id',
    public.create_share_request(
        'buy', 1, 'b1000000-0000-0000-0000-000000000001'::uuid
    ) ->> 'id',
    true
);
select is(
    public.cancel_share_request(current_setting('test.reject_request_id')::uuid) ->> 'status',
    'cancelled',
    'member can cancel their open request'
);
select throws_like(
    $$select public.cancel_share_request(current_setting('test.reject_request_id')::uuid)$$,
    'conflict%',
    'cancelled request cannot be cancelled again'
);
select throws_like(
    $$select public.send_share_request_message(
        current_setting('test.reject_request_id')::uuid,
        'Message after cancelling'
    )$$,
    'conflict%',
    'closed request chat refuses new messages'
);
select set_config(
    'test.reject_request_id',
    public.create_share_request(
        'buy', 1, 'b1000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'id',
    true
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select throws_like(
    $$select public.reject_share_trade_request(
        current_setting('test.reject_request_id')::uuid, '   '
    )$$,
    'validation_failed%',
    'rejection requires a reason'
);
select is(
    public.reject_share_trade_request(
        current_setting('test.reject_request_id')::uuid,
        'Payment reference did not match'
    ) ->> 'status',
    'rejected',
    'assigned reviewer rejects a request with a reason'
);
select is(
    (select rejection_reason from public.share_requests
     where id = current_setting('test.reject_request_id')::uuid),
    'Payment reference did not match',
    'rejection reason is stored on the request'
);
select is(
    (select count(*)::integer from public.share_request_messages
     where request_id = current_setting('test.reject_request_id')::uuid
       and is_system
       and body like 'Request rejected:%'),
    1,
    'rejection posts a system message to the chat'
);

reset role;
select is(
    (select count(*)::integer from public.notifications
     where user_id = '11111111-1111-1111-1111-111111111112'
       and kind = 'share.request_status'
       and data ->> 'status' = 'rejected'),
    1,
    'rejection notifies the member'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111112', true);
select throws_like(
    $$select public.send_share_request_message(
        current_setting('test.reject_request_id')::uuid,
        'Can we still chat?'
    )$$,
    'conflict%',
    'rejected request chat is closed'
);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.reject_request_id')::uuid,
        'b1000000-0000-0000-0000-000000000003'::uuid,
        'PAY-REJECTED'
    )$$,
    'conflict%',
    'rejected request cannot be approved'
);

-- Approval refuses the request owner and non-reviewer staff.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.buy_request_id')::uuid,
        'c1000000-0000-0000-0000-000000000001'::uuid
    )$$,
    'forbidden%',
    'member cannot approve their own request'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', true);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.buy_request_id')::uuid,
        'c1000000-0000-0000-0000-000000000002'::uuid
    )$$,
    'forbidden%',
    'unassigned non-reviewer staff cannot approve'
);

-- Buy approval requires a payment reference.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.buy_request_id')::uuid,
        'c1000000-0000-0000-0000-000000000003'::uuid
    )$$,
    'validation_failed: payment reference is required%',
    'buy approval requires a payment reference'
);
select is(
    public.set_share_request_payment_reference(
        current_setting('test.buy_request_id')::uuid,
        'PAY-BUY-001'
    ) ->> 'payment_reference',
    'PAY-BUY-001',
    'reviewer stores the buy payment reference'
);

-- Above the configured limit a second staff member must confirm.
reset role;
update public.app_settings
set value = '100'::jsonb
where key = 'share_approval_limit_etb';
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.buy_request_id')::uuid,
        'c1000000-0000-0000-0000-000000000004'::uuid
    )$$,
    'second_confirmation_required%',
    'approval above the limit requires second confirmation'
);
select is(
    public.confirm_share_request_approval(
        current_setting('test.buy_request_id')::uuid
    ) ->> 'second_confirmed_by',
    '66666666-6666-6666-6666-666666666666',
    'one staff member records the second confirmation'
);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.buy_request_id')::uuid,
        'c1000000-0000-0000-0000-000000000005'::uuid
    )$$,
    'second_confirmation_required%',
    'the same staff member cannot both confirm and approve'
);

-- A different reviewer approves and executes the real buy.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111112', true);
select set_config(
    'test.approved_buy',
    public.approve_share_request(
        current_setting('test.buy_request_id')::uuid,
        'c1000000-0000-0000-0000-000000000006'::uuid
    )::text,
    true
);
select is(
    current_setting('test.approved_buy')::jsonb ->> 'status',
    'completed',
    'second reviewer approval completes the buy request'
);
select is(
    current_setting('test.approved_buy')::jsonb ->> 'amount',
    '200.00',
    'buy approval records the live amount'
);
select is(
    current_setting('test.approved_buy')::jsonb -> 'request' ->> 'status',
    'completed',
    'request payload reports completed status'
);
select ok(
    (current_setting('test.approved_buy')::jsonb ->> 'receipt_number') like 'SHR-%',
    'completed request has a receipt number'
);
select is(
    public.approve_share_request(
        current_setting('test.buy_request_id')::uuid,
        'c1000000-0000-0000-0000-000000000006'::uuid
    ) ->> 'receipt_number',
    current_setting('test.approved_buy')::jsonb ->> 'receipt_number',
    'replaying the approval key returns the same receipt'
);

reset role;
select is(
    (select shares from public.member_holdings
     where member_id = '11111111-1111-1111-1111-111111111111'),
    2::bigint,
    'approved buy increases the member holding'
);
select is(
    (select sold_shares from public.share_state where id = 1),
    2::bigint,
    'approved buy increases sold shares'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    200.00::numeric,
    'approved buy increases pooled cash'
);
select is(
    (select count(*)::integer from public.share_ledger
     where ref_request_id = current_setting('test.buy_request_id')::uuid
       and kind = 'issue' and shares = 2 and amount = 200.00),
    1,
    'approved buy writes one issue ledger row'
);
select is(
    (select count(*)::integer from public.cash_ledger
     where payment_ref = 'PAY-BUY-001' and direction = 'in'
       and category = 'share_purchase' and amount = 200.00),
    1,
    'approved buy writes one cash-in ledger row'
);
select is(
    (select count(*)::integer from public.audit_log
     where action = 'share.request_buy_approved'
       and entity_id = current_setting('test.buy_request_id')),
    1,
    'approved buy writes an audit row'
);
select is(
    (select count(*)::integer from public.outbox_events
     where event_type = 'share.request_completed'
       and payload ->> 'request_id' = current_setting('test.buy_request_id')),
    1,
    'approved buy enqueues a completion outbox event'
);
select is(
    (select count(*)::integer from public.notifications
     where user_id = '11111111-1111-1111-1111-111111111111'
       and kind = 'share.request_completed'
       and data ->> 'receipt_number'
           = current_setting('test.approved_buy')::jsonb ->> 'receipt_number'),
    1,
    'approved buy notifies the member with the receipt'
);
select is(
    (select count(*)::integer from public.share_request_messages
     where request_id = current_setting('test.buy_request_id')::uuid
       and is_system and body like 'Request completed:%Receipt SHR-%'),
    1,
    'approved buy posts final price, receipt and shares to the chat'
);
select is(
    (select count(*)::integer from public.share_price_snapshots
     where sold_shares = 2 and price = 100.00),
    1,
    'approved buy records one price snapshot for the new state'
);
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_my_share_holding_summary() ->> 'shares',
    '2',
    'member holding summary reports bought shares'
);
select is(
    public.get_my_share_holding_summary() ->> 'average_buy_price',
    '100.00',
    'holding summary reports weighted average buy price'
);

-- Sell approval executes a real redemption at the live price.
reset role;
update public.app_settings
set value = '0'::jsonb
where key = 'share_approval_limit_etb';
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.create_share_request('sell', 5, 'd1000000-0000-0000-0000-000000000001'::uuid)$$,
    'insufficient_shares%',
    'sell request cannot exceed owned shares after buy'
);
select set_config(
    'test.sell_request_id',
    public.create_share_request(
        'sell', 1, 'd1000000-0000-0000-0000-000000000002'::uuid
    ) ->> 'id',
    true
);
select is(
    (select type from public.share_requests
     where id = current_setting('test.sell_request_id')::uuid),
    'sell',
    'sell request is stored as a sell trade'
);

reset role;
delete from public.app_settings where key = 'share_approval_limit_etb';
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.sell_request_id')::uuid,
        'd1000000-0000-0000-0000-000000000003'::uuid
    )$$,
    'server_error: share approval limit setting is missing',
    'approval refuses when the limit setting is missing'
);

reset role;
insert into public.app_settings (key, value, description)
values ('share_approval_limit_etb', '0'::jsonb,
    'Trade amount above which a second staff confirmation is required; 0 means unlimited');
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select set_config(
    'test.approved_sell',
    public.approve_share_request(
        current_setting('test.sell_request_id')::uuid,
        'd1000000-0000-0000-0000-000000000004'::uuid
    )::text,
    true
);
select is(
    current_setting('test.approved_sell')::jsonb ->> 'status',
    'completed',
    'admin approval completes the sell request'
);
select is(
    current_setting('test.approved_sell')::jsonb ->> 'amount',
    '100.00',
    'sell approval records the live redemption amount'
);
select is(
    current_setting('test.approved_sell')::jsonb ->> 'payment_reference',
    'SALE-' || upper(substr(
        replace(current_setting('test.sell_request_id'), '-', ''), 1, 12
    )),
    'sell approval records a generated payout reference'
);

reset role;
select is(
    (select shares from public.member_holdings
     where member_id = '11111111-1111-1111-1111-111111111111'),
    1::bigint,
    'approved sell reduces the member holding'
);
select is(
    (select sold_shares from public.share_state where id = 1),
    1::bigint,
    'approved sell reduces sold shares'
);
select is(
    (select pooled_cash from public.share_state where id = 1),
    100.00::numeric,
    'approved sell reduces pooled cash'
);
select is(
    (select count(*)::integer from public.share_ledger
     where ref_request_id = current_setting('test.sell_request_id')::uuid
       and kind = 'redeem' and shares = -1 and amount = -100.00),
    1,
    'approved sell writes one redeem ledger row'
);
select is(
    (select count(*)::integer from public.cash_ledger
     where direction = 'out' and category = 'share_redemption'
       and amount = 100.00
       and payment_ref = current_setting('test.approved_sell')::jsonb ->> 'payment_reference'),
    1,
    'approved sell writes one cash-out ledger row'
);
select is(
    (select count(*)::integer from public.audit_log
     where action = 'share.request_sell_approved'
       and entity_id = current_setting('test.sell_request_id')),
    1,
    'approved sell writes an audit row'
);
select is(
    (select count(*)::integer from public.notifications
     where user_id = '11111111-1111-1111-1111-111111111111'
       and kind = 'share.request_completed'
       and data ->> 'type' = 'sell'),
    1,
    'approved sell notifies the member'
);
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    public.get_my_share_holding_summary() ->> 'shares',
    '1',
    'holding summary reflects the completed sale'
);

-- Market switch blocks new requests and approvals, but not closes.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select set_config(
    'test.closed_request_id',
    public.create_share_request(
        'buy', 1, 'e1000000-0000-0000-0000-000000000001'::uuid
    ) ->> 'id',
    true
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select is(
    public.update_setting('share_market_open', 'false'::jsonb) ->> 'changed',
    'true',
    'admin closes the share market'
);
select is(
    public.get_share_market_summary() ->> 'market_open',
    'false',
    'market summary reports the closed switch'
);
select is(
    public.get_share_about() ->> 'market_open',
    'false',
    'about panel reports the closed switch'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select throws_like(
    $$select public.create_share_request('buy', 1, 'e1000000-0000-0000-0000-000000000002'::uuid)$$,
    'market_closed%',
    'closed market refuses new member requests'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '66666666-6666-6666-6666-666666666666', true);
select throws_like(
    $$select public.approve_share_request(
        current_setting('test.closed_request_id')::uuid,
        'e1000000-0000-0000-0000-000000000003'::uuid
    )$$,
    'market_closed%',
    'closed market refuses staff approval'
);
select is(
    public.reject_share_trade_request(
        current_setting('test.closed_request_id')::uuid,
        'Trading paused'
    ) ->> 'status',
    'rejected',
    'staff can still reject while the market is closed'
);
select is(
    public.update_setting('share_market_open', 'true'::jsonb) ->> 'changed',
    'true',
    'admin reopens the share market'
);

-- Balance invariants remain clean after all completed trades.
reset role;
select is(
    (select count(*)::integer from public.check_balances_internal()),
    0,
    'check_balances_internal stays clean after buy and sell approvals'
);

select * from finish();
rollback;

