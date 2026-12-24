-- Maida operation roles/authorization deploy part 19
-- Source: supabase/migrations/20261223090300_role_permission_matrix.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.reject_share_request(
    p_request_id uuid,
    p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'treasurer', 'admin', 'cashier']::public.app_role[]
    );
    v_request public.share_requests;
    v_before jsonb;
    v_response jsonb;
begin
    if nullif(btrim(p_reason), '') is null then
        raise exception 'validation_failed: rejection reason is required';
    end if;

    select * into v_request
    from public.share_requests as r
    where r.id = p_request_id
    for update;

    if not found then
        raise exception 'validation_failed: share request not found';
    end if;

    if v_request.status = 'rejected' then
        return jsonb_build_object(
            'request_id', v_request.id,
            'status', v_request.status,
            'reason', v_request.rejection_reason,
            'rejected_at', public.iso_utc(v_request.reviewed_at)
        );
    end if;
    if v_request.status <> 'pending' then
        raise exception 'validation_failed: request is already %', v_request.status;
    end if;

    v_before := to_jsonb(v_request);

    update public.share_requests
    set
        status = 'rejected',
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        rejection_reason = btrim(p_reason)
    where id = p_request_id
    returning * into v_request;

    perform public.write_audit(
        v_uid,
        'share.request_rejected',
        'share_requests',
        v_request.id::text,
        v_before,
        to_jsonb(v_request),
        null
    );

    v_response := jsonb_build_object(
        'request_id', v_request.id,
        'status', v_request.status,
        'reason', v_request.rejection_reason,
        'rejected_at', public.iso_utc(v_request.reviewed_at)
    );
    return v_response;
end;
$$;

-- Cash ledger list for admin screen. No begin/commit.
create or replace function public.list_cash_ledger(p_limit integer default 50)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_staff(array['admin','treasurer','board_chair','accountant','finance_manager']::public.app_role[]);
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', c.id,
      'direction', c.direction,
      'category', c.category,
      'amount', public.format_money(c.amount),
      'memo', c.memo,
      'payment_ref', c.payment_ref,
      'created_at', public.iso_utc(c.created_at),
      'created_by', c.created_by
    ) order by c.created_at desc)
    from (
      select * from public.cash_ledger order by created_at desc, id desc limit greatest(1, least(coalesce(p_limit,50), 200))
    ) c
  ), '[]'::jsonb);
end;
$$;

revoke all on function public.list_cash_ledger(integer) from public, anon;

grant execute on function public.list_cash_ledger(integer) to authenticated;

revoke all on function public.is_disabled_staff(uuid) from public, anon, authenticated;

grant execute on function public.is_disabled_staff(uuid) to service_role;

revoke all on function public.require_verified() from public, anon;

revoke all on function public.require_state_reader() from public, anon;

revoke all on function public.require_balance_reader() from public, anon;

grant execute on function public.review_document(uuid, text, text) to authenticated, service_role;

grant execute on function public.decide_registration(uuid, text, text, uuid[]) to authenticated, service_role;

grant execute on function public.get_review_queue(text, integer) to authenticated, service_role;

grant execute on function public.get_submission_detail(uuid) to authenticated, service_role;

grant execute on function public.get_kyc_submission_detail(uuid) to authenticated, service_role;

commit;
