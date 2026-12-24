-- Maida operation roles/authorization deploy part 17
-- Source: supabase/migrations/20261223090300_role_permission_matrix.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.get_kyc_submission_detail(p_submission_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_sub public.kyc_submissions;
begin
    perform public.require_staff(
        array['secretary', 'admin', 'registration_reviewer']::public.app_role[]
    );
    select * into v_sub from public.kyc_submissions
    where id = p_submission_id;
    if not found then
        raise exception 'validation_failed: submission not found';
    end if;
    return jsonb_build_object(
        'submission', jsonb_build_object(
            'id', v_sub.id,
            'member_id', v_sub.member_id,
            'status', v_sub.status,
            'version', v_sub.version,
            'submitted_at', public.iso_utc(v_sub.submitted_at),
            'decision_reason', v_sub.decision_reason
        ),
        'member', (
            select jsonb_build_object(
                'member_no', m.member_no,
                'full_name', m.full_name,
                'phone', m.phone,
                'email', m.email,
                'town', m.town,
                'occupation', m.occupation
            ) from public.members as m where m.id = v_sub.member_id
        ),
        'profile', (
            select to_jsonb(p) - 'submission_id' - 'member_id'
            from public.members_kyc_profile as p
            where p.submission_id = v_sub.id
        ),
        'documents', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', l.id,
                'doc_type', l.doc_type,
                'status', l.status,
                'storage_path', l.storage_path,
                'reject_reason', l.reject_reason,
                'liveness_meta', l.liveness_meta,
                'created_at', public.iso_utc(l.created_at)
            ) order by l.doc_type)
            from (
                select distinct on (doc_type) *
                from public.kyc_documents
                where submission_id = v_sub.id
                order by doc_type, created_at desc, id desc
            ) as l
        ), '[]'::jsonb)
    );
end;
$$;

create or replace function public.list_pending_requests()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_result jsonb;
begin
    perform public.require_staff(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin', 'cashier']::public.app_role[]
    );

    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'request_id', r.id,
                    'kind', r.kind,
                    'member_id', r.member_id,
                    'member_no', m.member_no,
                    'full_name', m.full_name,
                    'phone', m.phone,
                    'shares', r.shares,
                    'price_per_share', public.format_money(r.price_per_share),
                    'amount', public.format_money(r.amount),
                    'status', r.status,
                    'created_at', public.iso_utc(r.created_at)
                )
                order by r.created_at asc
            ),
            '[]'::jsonb
        )
    )
    into v_result
    from public.share_requests as r
    join public.members as m on m.id = r.member_id
    where r.status = 'pending' and r.kind = 'purchase';

    return v_result;
end;
$$;

commit;
