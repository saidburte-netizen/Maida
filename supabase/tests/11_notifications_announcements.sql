begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(8);

-- Secretary drafts and publishes a member announcement.
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select public.save_announcement(
    null,
    'Test announcement',
    'This announcement is visible to verified members.',
    'members',
    true,
    null
);
select public.publish_announcement(
    (select id from public.list_announcements_admin() where title = 'Test announcement')
);
select is(
    (select count(*)::integer from public.list_announcements_admin()),
    1,
    'staff admin feed lists the announcement'
);

-- Verified member sees the published announcement and can mark it read.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    (select count(*)::integer from public.list_announcements()),
    1,
    'verified member sees published announcements'
);
select is(
    (select is_read from public.list_announcements() where title = 'Test announcement'),
    false,
    'announcement starts unread'
);
select public.mark_announcement_read(
    (select id from public.list_announcements() where title = 'Test announcement')
);
select is(
    (select is_read from public.list_announcements() where title = 'Test announcement'),
    true,
    'member can mark an announcement read'
);

-- Service-side notification helper then member notification RPCs.
reset role;
set local role service_role;
select public.notify_user(
    '11111111-1111-1111-1111-111111111111',
    'test.notice',
    'Notification title',
    'Notification body',
    '{}'::jsonb
);
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    (select count(*)::integer from public.list_my_notifications(true)),
    1,
    'member sees their unread notification'
);
select is(
    (select title from public.list_my_notifications(true) limit 1),
    'Notification title',
    'notification title is returned'
);
select is(
    (public.mark_all_notifications_read() ->> 'marked')::integer,
    1,
    'mark-all reports one notification marked'
);
select is(
    (select count(*)::integer from public.list_my_notifications(true)),
    0,
    'no unread notifications remain'
);

select * from finish();
rollback;
