begin;

set search_path = public, extensions;

\ir _fixtures.psql

select no_plan();

reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true
);
select public.save_course(
    null,
    'files-course',
    'Files course',
    'የፋይሎች ኮርስ',
    'Koorasii faayilootaa',
    'Course with files',
    'Course with downloadable materials',
    'financial_literacy'
);
select set_config(
    'test.course_id',
    (select course_id from public.list_all_courses() where code = 'files-course')::text,
    true
);
select public.set_course_status(
    current_setting('test.course_id')::uuid, 'published'
);

select is(
    public.add_course_material(
        current_setting('test.course_id')::uuid,
        'Guide.pdf',
        current_setting('test.course_id')
        || '/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa_Guide.pdf',
        'application/pdf',
        1024
    ) ->> 'title',
    'Guide.pdf',
    'staff can add a course material'
);
select is(
    (
        select count(*)::integer
        from jsonb_array_elements(public.list_course_materials(
            current_setting('test.course_id')::uuid
        ))
    ),
    1,
    'staff lists the added material'
);

reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true
);
select is(
    (
        select count(*)::integer
        from jsonb_array_elements(public.list_course_materials(
            current_setting('test.course_id')::uuid
        ))
    ),
    1,
    'members can list materials of a published course'
);
select throws_like(
    $$select public.add_course_material(
        current_setting('test.course_id')::uuid,
        'Bad.pdf',
        current_setting('test.course_id') || '/bad.pdf',
        'application/pdf',
        1024
    )$$,
    'forbidden%',
    'members cannot add course materials'
);

reset role;
set local role authenticated;
select set_config(
    'request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true
);
select is(
    public.remove_course_material(
        (
            select (m ->> 'id')::uuid
            from jsonb_array_elements(public.list_course_materials(
                current_setting('test.course_id')::uuid
            )) as m
            limit 1
        )
    ) ->> 'removed',
    'true',
    'staff can remove a course material'
);
select is(
    (
        select count(*)::integer
        from jsonb_array_elements(public.list_course_materials(
            current_setting('test.course_id')::uuid
        ))
    ),
    0,
    'removed materials disappear from the list'
);

-- Bucket metadata is readable by the test owner.
reset role;
select ok(
    (select allowed_mime_types from storage.buckets where id = 'course-files')
        @> array['application/msword', 'application/vnd.ms-powerpoint']::text[],
    'course-files bucket accepts DOC and PPT uploads'
);
select is(
    (select file_size_limit from storage.buckets where id = 'course-files'),
    26214400::bigint,
    'course-files bucket keeps the 25 MB size limit'
);
select ok(
    not has_function_privilege(
        'anon', 'public.add_course_material(uuid, text, text, text, bigint)',
        'EXECUTE'
    ),
    'anonymous users cannot add course materials'
);

select * from finish();
rollback;
