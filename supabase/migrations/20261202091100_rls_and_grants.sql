-- Maida SACCO: row-level security and Data API privileges.
-- All balance writes go through SECURITY DEFINER RPCs; no authenticated role
-- receives INSERT/UPDATE/DELETE on balance tables.
-- Rollback plan: docs/ROLLBACK.md#20261202091100.

begin;

create or replace function public.member_owns_share_ledger(p_ledger_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.share_ledger as l
        where l.id = p_ledger_id
          and l.member_id = auth.uid()
    );
$$;

alter table public.members enable row level security;
alter table public.staff_roles enable row level security;
alter table public.share_state enable row level security;
alter table public.share_ledger enable row level security;
alter table public.cash_ledger enable row level security;
alter table public.member_holdings enable row level security;
alter table public.share_requests enable row level security;
alter table public.approvals enable row level security;
alter table public.share_snapshots enable row level security;
alter table public.valuation_policies enable row level security;
alter table public.audit_log enable row level security;
alter table public.outbox_events enable row level security;
alter table public.idempotency_keys enable row level security;
alter table public.api_clients enable row level security;
alter table public.api_call_log enable row level security;
alter table public.api_rate_limits enable row level security;
alter table public.app_settings enable row level security;

drop policy if exists members_select on public.members;
create policy members_select on public.members
for select to authenticated
using (
    id = auth.uid()
    or public.has_any_role(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

drop policy if exists staff_roles_select on public.staff_roles;
create policy staff_roles_select on public.staff_roles
for select to authenticated
using (user_id = auth.uid() or public.has_role('admin'::public.app_role));

drop policy if exists share_state_select on public.share_state;
create policy share_state_select on public.share_state
for select to authenticated
using (true);

drop policy if exists share_ledger_select on public.share_ledger;
create policy share_ledger_select on public.share_ledger
for select to authenticated
using (
    member_id = auth.uid()
    or public.has_any_role(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

drop policy if exists cash_ledger_select on public.cash_ledger;
create policy cash_ledger_select on public.cash_ledger
for select to authenticated
using (
    public.has_any_role(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    )
    or public.member_owns_share_ledger(ref_share_ledger_id)
);

drop policy if exists member_holdings_select on public.member_holdings;
create policy member_holdings_select on public.member_holdings
for select to authenticated
using (
    member_id = auth.uid()
    or public.has_any_role(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

drop policy if exists share_requests_select on public.share_requests;
create policy share_requests_select on public.share_requests
for select to authenticated
using (
    member_id = auth.uid()
    or public.has_any_role(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

drop policy if exists approvals_select on public.approvals;
create policy approvals_select on public.approvals
for select to authenticated
using (
    requested_by = auth.uid()
    or public.has_any_role(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

drop policy if exists share_snapshots_select on public.share_snapshots;
create policy share_snapshots_select on public.share_snapshots
for select to authenticated
using (true);

drop policy if exists valuation_policies_select on public.valuation_policies;
create policy valuation_policies_select on public.valuation_policies
for select to authenticated
using (true);

drop policy if exists audit_log_select on public.audit_log;
create policy audit_log_select on public.audit_log
for select to authenticated
using (
    public.has_any_role(
        array['board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

drop policy if exists app_settings_select on public.app_settings;
create policy app_settings_select on public.app_settings
for select to authenticated
using (
    public.has_any_role(
        array['secretary', 'treasurer', 'board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

drop policy if exists api_call_log_select on public.api_call_log;
create policy api_call_log_select on public.api_call_log
for select to authenticated
using (
    public.has_any_role(
        array['board_chair', 'control_committee', 'admin']::public.app_role[]
    )
);

-- No policies exist for outbox_events, idempotency_keys, api_clients and
-- api_rate_limits: only service_role (which bypasses RLS) may touch them.

revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;

grant select on public.members to authenticated;
grant select on public.staff_roles to authenticated;
grant select on public.share_state to authenticated;
grant select on public.share_ledger to authenticated;
grant select on public.cash_ledger to authenticated;
grant select on public.member_holdings to authenticated;
grant select on public.share_requests to authenticated;
grant select on public.approvals to authenticated;
grant select on public.share_snapshots to authenticated;
grant select on public.valuation_policies to authenticated;
grant select on public.audit_log to authenticated;
grant select on public.app_settings to authenticated;
grant select on public.api_call_log to authenticated;

grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;

-- Functions are executable by PUBLIC by default. Reset that and grant only the
-- documented RPC surface plus helpers referenced from RLS policies.
revoke execute on all functions in schema public from public;
revoke execute on all functions in schema public from anon;
revoke execute on all functions in schema public from authenticated;

-- Future functions must be granted explicitly; the PostgreSQL default would
-- otherwise make them executable by PUBLIC.
alter default privileges in schema public
    revoke execute on functions from public, anon, authenticated;

grant execute on function public.has_role(public.app_role) to authenticated, service_role;
grant execute on function public.has_any_role(public.app_role[]) to authenticated, service_role;
grant execute on function public.is_staff() to authenticated, service_role;
grant execute on function public.member_owns_share_ledger(bigint) to authenticated, service_role;

grant execute on function public.get_share_state() to authenticated, service_role;
grant execute on function public.get_share_history(integer, bigint) to authenticated, service_role;
grant execute on function public.get_my_profile() to authenticated, service_role;
grant execute on function public.get_my_holdings() to authenticated, service_role;
grant execute on function public.list_my_requests() to authenticated, service_role;
grant execute on function public.list_my_transactions(integer, bigint) to authenticated, service_role;

grant execute on function public.complete_registration(text, text, text, text, text, text)
    to authenticated, service_role;
grant execute on function public.request_share_purchase(bigint, uuid) to authenticated, service_role;

grant execute on function public.list_pending_requests() to authenticated, service_role;
grant execute on function public.confirm_share_purchase(uuid, numeric, text, uuid)
    to authenticated, service_role;
grant execute on function public.reject_share_request(uuid, text) to authenticated, service_role;
grant execute on function public.redeem_shares(uuid, bigint, uuid) to authenticated, service_role;
grant execute on function public.post_cash_entry(
    public.cash_category, public.cash_direction, numeric, text, uuid
) to authenticated, service_role;

grant execute on function public.set_offer_price(numeric, text) to authenticated, service_role;
grant execute on function public.increase_authorized_shares(bigint, text) to authenticated, service_role;
grant execute on function public.post_valuation_adjustment(numeric, text) to authenticated, service_role;
grant execute on function public.reverse_ledger_entry(text, bigint, text) to authenticated, service_role;
grant execute on function public.list_approvals() to authenticated, service_role;
grant execute on function public.approve_pending(uuid) to authenticated, service_role;
grant execute on function public.reject_pending(uuid, text) to authenticated, service_role;

grant execute on function public.review_member(uuid, text, text) to authenticated, service_role;
grant execute on function public.list_member_queue() to authenticated, service_role;
grant execute on function public.list_audit_log(integer, bigint) to authenticated, service_role;
grant execute on function public.grant_staff_role(uuid, public.app_role) to authenticated, service_role;
grant execute on function public.revoke_staff_role(uuid, public.app_role) to authenticated, service_role;
grant execute on function public.check_balances() to authenticated, service_role;

commit;
