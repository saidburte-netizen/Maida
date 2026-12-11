-- Cash ledger list for admin screen. No begin/commit.
create or replace function public.list_cash_ledger(p_limit integer default 50)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_staff(array['admin','treasurer','finance_manager','board_chair']::public.app_role[]);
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
