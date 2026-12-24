-- Maida operation roles/authorization deploy part 16
-- Source: supabase/migrations/20261223090300_role_permission_matrix.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.get_review_queue(
    p_filter text default 'registrations',
    p_page integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_result jsonb;
begin
    perform public.require_staff(array['secretary', 'admin', 'registration_reviewer']::public.app_role[]);
    if p_filter is null or p_filter not in ('registrations', 'documents', 'all') then
        raise exception 'validation_failed: unsupported queue filter';
    end if;
    if coalesce(p_page, 0) > 1000 then
        raise exception 'validation_failed: page is too large';
    end if;
    select jsonb_build_object(
        'items', coalesce(jsonb_agg(to_jsonb(q) order by q.submitted_at desc), '[]'::jsonb),
        'page', greatest(coalesce(p_page, 0), 0)
    ) into v_result
    from (
        select s.id, s.member_id, m.member_no, m.full_name, s.version,
            s.status, s.submitted_at,
            greatest(0, floor(extract(epoch from (clock_timestamp() - s.submitted_at)) / 3600))::integer as age_hours
        from public.kyc_submissions s
        join public.members m on m.id = s.member_id
        where s.status in ('submitted', 'in_review', 'needs_changes')
          and (
              p_filter <> 'documents'
              or exists (
                  select 1 from public.kyc_documents d
                  where d.submission_id = s.id and d.status = 'pending'
              )
          )
        order by s.submitted_at desc
        limit 25 offset greatest(coalesce(p_page, 0), 0) * 25
    ) q;
    return v_result;
end;
$$;

create or replace function public.get_submission_detail(p_submission_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['secretary', 'admin', 'registration_reviewer']::public.app_role[]);
    v_submission public.kyc_submissions;
    v_member public.members;
    v_profile public.members_kyc_profile;
    v_result jsonb;
begin
    select * into v_submission from public.kyc_submissions
    where id = p_submission_id;
    if not found then raise exception 'validation_failed: submission not found'; end if;
    if v_submission.member_id = v_uid then
        raise exception 'forbidden: staff cannot review their own submission';
    end if;
    select * into v_member from public.members where id = v_submission.member_id;
    select * into v_profile from public.members_kyc_profile
    where submission_id = p_submission_id;
    select jsonb_build_object(
        'submission', to_jsonb(v_submission),
        'member', jsonb_build_object(
            'member_no', v_member.member_no, 'full_name', v_member.full_name,
            'phone', v_member.phone, 'email', v_member.email, 'town', v_member.town,
            'occupation', v_member.occupation
        ),
        'profile', to_jsonb(v_profile),
        'documents', coalesce(jsonb_agg(to_jsonb(d) order by d.created_at), '[]'::jsonb)
    ) into v_result
    from public.kyc_documents d
    where d.submission_id = p_submission_id;
    perform public.write_audit(
        v_uid, 'kyc.submission_viewed', 'kyc_submissions',
        p_submission_id::text, null,
        jsonb_build_object('document_count', jsonb_array_length(v_result -> 'documents')),
        null
    );
    return v_result;
end;
$$;

commit;
