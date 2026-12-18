-- Task B: accept legacy DOC/PPT files in the existing private course-files
-- bucket. Additive/forward-only; existing allowed types are preserved.

begin;

update storage.buckets
set allowed_mime_types = array[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-powerpoint',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'image/jpeg',
    'image/png',
    'image/webp',
    'video/mp4'
]
where id = 'course-files';

commit;
