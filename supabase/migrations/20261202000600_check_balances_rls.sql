begin;

create or replace function public.check_balances()
returns table(check_code text, expected text, actual text)
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  s public.share_state;
  v_holdings_sum bigint;
  v_ledger_shares bigint;
  v_ledger_value numeric(18,2);
  v_cash numeric(18,2);
  v_csv numeric(18,2);
  v_latest_snapshot public.share_snapshots;
begin
  select * into s from public.share_state where id=1;
  select coalesce(sum(shares),0) into v_holdings_sum from public.member_holdings;
  select coalesce(sum(shares),0) into v_ledger_shares from public.share_ledger;
  select coalesce(sum(amount),0) into v_ledger_value from public.share_ledger;
  select coalesce(sum(case when direction='in' then amount else -amount end),0) into v_cash from public.cash_ledger;
  v_csv := public.current_share_value(s.pooled_cash, s.net_other_assets, s.sold_shares, s.offer_price);
  select * into v_latest_snapshot from public.share_snapshots order by version desc limit 1;

  if (s.sold_shares + (s.authorized_shares - s.sold_shares)) <> s.authorized_shares then
    return query select 'share_total_mismatch', s.authorized_shares::text, (s.sold_shares + (s.authorized_shares-s.sold_shares))::text;
  end if;
  if s.sold_shares <> v_ledger_shares then
    return query select 'sold_shares_ledger_mismatch', s.sold_shares::text, v_ledger_shares::text;
  end if;
  if s.sold_shares <> v_holdings_sum then
    return query select 'sold_shares_holdings_mismatch', s.sold_shares::text, v_holdings_sum::text;
  end if;
  if s.sold_value <> v_ledger_value then
    return query select 'sold_value_mismatch', to_char(s.sold_value,'FM9999999999990.00'), to_char(v_ledger_value,'FM9999999999990.00');
  end if;
  if s.pooled_cash <> v_cash then
    return query select 'pooled_cash_mismatch', to_char(s.pooled_cash,'FM9999999999990.00'), to_char(v_cash,'FM9999999999990.00');
  end if;
  if s.sold_shares < 0 or s.pooled_cash < 0 or (s.authorized_shares-s.sold_shares) < 0 then
    return query select 'negative_balance', 'non-negative', jsonb_build_object('sold_shares',s.sold_shares,'pooled_cash',s.pooled_cash,'remaining',s.authorized_shares-s.sold_shares)::text;
  end if;
  if exists (select 1 from public.member_holdings where shares < 0) then
    return query select 'negative_holding', '>=0', 'found negative holding';
  end if;
  if v_latest_snapshot.version is not null and v_latest_snapshot.version <> s.version then
    return query select 'snapshot_version_mismatch', s.version::text, v_latest_snapshot.version::text;
  end if;
  return;
end; $$;

-- RLS baseline
alter table public.members enable row level security;
alter table public.staff_roles enable row level security;
alter table public.share_state enable row level security;
alter table public.share_snapshots enable row level security;
alter table public.share_ledger enable row level security;
alter table public.cash_ledger enable row level security;
alter table public.member_holdings enable row level security;
alter table public.share_requests enable row level security;
alter table public.approvals enable row level security;
alter table public.audit_log enable row level security;
alter table public.outbox_events enable row level security;
alter table public.api_clients enable row level security;
alter table public.valuation_policies enable row level security;

-- Members: read own; staff read for review/admin roles.
drop policy if exists members_read_own on public.members;
create policy members_read_own on public.members for select using (auth.uid() = id or exists (
  select 1 from public.staff_roles sr where sr.user_id = auth.uid() and sr.role in ('secretary','admin','treasurer','board_chair','control_committee')
));

drop policy if exists share_state_read_verified on public.share_state;
create policy share_state_read_verified on public.share_state for select using (
  exists (select 1 from public.members m where m.id = auth.uid() and m.status='verified')
  or exists (select 1 from public.staff_roles sr where sr.user_id = auth.uid() and sr.role in ('secretary','treasurer','board_chair','control_committee','admin'))
);

drop policy if exists share_snapshots_read on public.share_snapshots;
create policy share_snapshots_read on public.share_snapshots for select using (
  exists (select 1 from public.members m where m.id = auth.uid() and m.status='verified')
  or exists (select 1 from public.staff_roles sr where sr.user_id = auth.uid() and sr.role in ('secretary','treasurer','board_chair','control_committee','admin'))
);

drop policy if exists holdings_read_own on public.member_holdings;
create policy holdings_read_own on public.member_holdings for select using (member_id = auth.uid() or exists (
  select 1 from public.staff_roles sr where sr.user_id = auth.uid() and sr.role in ('secretary','treasurer','board_chair','control_committee','admin')
));

drop policy if exists requests_read_own_or_staff on public.share_requests;
create policy requests_read_own_or_staff on public.share_requests for select using (member_id = auth.uid() or exists (
  select 1 from public.staff_roles sr where sr.user_id = auth.uid() and sr.role in ('treasurer','board_chair','admin','control_committee')
));

-- Ledgers/audit/outbox/api_clients: no direct client access by default; staff reads through RPCs or specific policies as needed.
drop policy if exists staff_roles_read_self_or_admin on public.staff_roles;
create policy staff_roles_read_self_or_admin on public.staff_roles for select using (user_id = auth.uid() or exists (
  select 1 from public.staff_roles sr where sr.user_id = auth.uid() and sr.role='admin'
));

commit;
