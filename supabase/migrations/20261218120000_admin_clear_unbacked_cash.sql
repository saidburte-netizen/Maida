revoke all on function public.admin_quote_exchange(numeric, bigint) from public, anon;

revoke all on function public.admin_issue_shares(uuid, bigint, text, uuid) from public, anon;

revoke all on function public.admin_redeem_shares(uuid, bigint, text, uuid) from public, anon;

grant execute on function public.admin_quote_exchange(numeric, bigint) to authenticated;

grant execute on function public.admin_issue_shares(uuid, bigint, text, uuid) to authenticated;

grant execute on function public.admin_redeem_shares(uuid, bigint, text, uuid) to authenticated;

create or replace function public.admin_clear_unbacked_cash(
    p_memo text,
    p_idempotency_key uuid
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_existing jsonb;
    v_s public.share_state;
    v_before jsonb;
    v_cl public.cash_ledger;
    v_resp jsonb;
begin
    v_existing := public.idempotency_lookup(p_idempotency_key, 'admin_clear_unbacked_cash');
    if v_existing is not null then
        return v_existing;
    end if;
    select * into v_s from public.share_state where id = 1 for update;
    v_before := to_jsonb(v_s);
    if v_s.sold_shares <> 0 then
        raise exception 'validation_failed: shares are already sold; cash is backed by members';
    end if;
    if v_s.pooled_cash <= 0 then
        raise exception 'validation_failed: no pooled cash to clear';
    end if;
    insert into public.cash_ledger (direction, category, amount, memo, idempotency_key, created_by)
    values ('out', 'adjustment', v_s.pooled_cash,
            coalesce(nullif(btrim(p_memo), ''), 'Clear test cash with no shares sold'),
            p_idempotency_key, v_uid)
    returning * into v_cl;
    update public.share_state set pooled_cash = 0 where id = 1;
    perform public.apply_state_change(
        v_uid, 'cash.cleared_unbacked', 'cash_ledger', v_cl.id::text,
        jsonb_build_object('state', v_before),
        jsonb_build_object('cash_ledger_id', v_cl.id),
        p_idempotency_key, 'cash.posted',
        jsonb_build_object('cash_ledger_id', v_cl.id, 'direction', 'out',
            'category', 'adjustment', 'amount', public.format_money(v_cl.amount),
            'posted_at', public.iso_utc(v_cl.created_at)));
    v_resp := jsonb_build_object('cleared', public.format_money(v_cl.amount),
        'cash_ledger_id', v_cl.id);
    perform public.idempotency_store(p_idempotency_key, 'admin_clear_unbacked_cash', v_resp);
    return v_resp;
end;
$$;

revoke all on function public.admin_clear_unbacked_cash(text, uuid) from public, anon;

grant execute on function public.admin_clear_unbacked_cash(text, uuid) to authenticated;
