begin;

set search_path = public, extensions;

\ir _fixtures.psql

select plan(8);

-- Staff create a draft course; it must be visible to admin listing but not to
-- the member catalog until published.
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select public.save_course(
    null,
    'test-course',
    'Test course',
    'የሙከራ ኮርስ',
    'Koorasii qormaataa',
    'Course summary',
    'Course description',
    'financial_literacy'
);
select is(
    (select count(*)::integer from public.list_all_courses()),
    1,
    'staff admin listing includes draft courses'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    (select count(*)::integer from public.list_courses()),
    0,
    'member catalog hides draft courses'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select public.set_course_status(
    (select course_id from public.list_all_courses() where code = 'test-course'),
    'published'
);
select public.save_offering(
    null,
    (select course_id from public.list_all_courses() where code = 'test-course'),
    'Cohort 1',
    current_date,
    current_date + 7,
    10,
    'open'
);

-- Published course and open offering are visible to a verified member.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    (select count(*)::integer from public.list_courses()),
    1,
    'member catalog includes published courses'
);
select is(
    public.apply_for_course((
        select (o ->> 'offering_id')::uuid
        from public.list_courses() as c,
             jsonb_array_elements(c.offerings) as o
        where c.code = 'test-course' and o ->> 'title' = 'Cohort 1'
    )) ->> 'status',
    'applied',
    'verified member can apply for an offering'
);
select is(
    (select status from public.list_my_enrollments() limit 1),
    'applied',
    'member sees their pending enrollment'
);

-- Secretary approves the enrollment.
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);
select is(
    public.decide_enrollment(
        (select enrollment_id from public.list_enrollments(null, 'applied')),
        'approved',
        'Seat confirmed'
    ) ->> 'status',
    'approved',
    'secretary can approve an enrollment'
);
select is(
    (select count(*)::integer from public.list_enrollments(null, 'approved')),
    1,
    'staff enrollment queue shows the approved enrollment'
);

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
select is(
    (select status from public.list_my_enrollments() limit 1),
    'approved',
    'member sees the approved enrollment'
);

select * from finish();
rollback;
