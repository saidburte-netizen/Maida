-- Maida SACCO · Part 5 of 10: courses, offerings, enrollments, certificates tables. Needs: core migrations.
-- Safe to re-run.
begin;


create sequence if not exists public.certificate_no_seq start with 1 increment by 1;

create table if not exists public.courses (
    id uuid primary key default gen_random_uuid(),
    code text not null unique check (code ~ '^[a-z0-9][a-z0-9-]{1,40}$'),
    title text not null check (length(trim(title)) > 0),
    title_am text,
    title_om text,
    summary text,
    description text,
    category text not null default 'general' check (category in (
        'entrepreneurship', 'financial_literacy', 'cooperative', 'general')),
    status text not null default 'draft'
        check (status in ('draft', 'published', 'archived')),
    created_by uuid references auth.users (id),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);
drop trigger if exists courses_set_updated_at on public.courses;
create trigger courses_set_updated_at before update on public.courses
for each row execute function public.set_updated_at();

create table if not exists public.course_offerings (
    id uuid primary key default gen_random_uuid(),
    course_id uuid not null references public.courses (id) on delete cascade,
    title text not null check (length(trim(title)) > 0),
    starts_on date,
    ends_on date,
    capacity integer check (capacity is null or capacity > 0),
    status text not null default 'open'
        check (status in ('draft', 'open', 'closed', 'completed', 'cancelled')),
    created_by uuid references auth.users (id),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint offering_dates check (ends_on is null or starts_on is null or ends_on >= starts_on)
);
create index if not exists offerings_course_idx on public.course_offerings (course_id, status);
drop trigger if exists offerings_set_updated_at on public.course_offerings;
create trigger offerings_set_updated_at before update on public.course_offerings
for each row execute function public.set_updated_at();

create table if not exists public.course_enrollments (
    id uuid primary key default gen_random_uuid(),
    offering_id uuid not null references public.course_offerings (id) on delete cascade,
    member_id uuid not null references public.members (id) on delete cascade,
    status text not null default 'applied' check (status in (
        'applied', 'approved', 'rejected', 'withdrawn', 'completed')),
    decided_by uuid references auth.users (id),
    decided_at timestamptz,
    decision_note text,
    completed_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (offering_id, member_id)
);
create index if not exists enrollments_member_idx on public.course_enrollments (member_id, created_at desc);
create index if not exists enrollments_queue_idx on public.course_enrollments (status, created_at);
drop trigger if exists enrollments_set_updated_at on public.course_enrollments;
create trigger enrollments_set_updated_at before update on public.course_enrollments
for each row execute function public.set_updated_at();

create table if not exists public.certificates (
    id uuid primary key default gen_random_uuid(),
    enrollment_id uuid not null unique references public.course_enrollments (id) on delete cascade,
    member_id uuid not null references public.members (id) on delete cascade,
    certificate_no text not null unique
        default ('MC-' || lpad(nextval('public.certificate_no_seq')::text, 6, '0')),
    issued_by uuid references auth.users (id),
    issued_at timestamptz not null default now()
);

alter table public.courses enable row level security;
alter table public.course_offerings enable row level security;
alter table public.course_enrollments enable row level security;
alter table public.certificates enable row level security;
revoke all on public.courses, public.course_offerings,
    public.course_enrollments, public.certificates from anon, authenticated;
revoke all on sequence public.certificate_no_seq from anon, authenticated;

commit;
