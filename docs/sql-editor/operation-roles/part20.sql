-- Maida operation roles/authorization deploy part 20
-- Source: supabase/migrations/20261223090300_role_permission_matrix.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

grant execute on function public.list_pending_requests() to authenticated, service_role;

grant execute on function public.confirm_share_purchase(uuid, numeric, text, uuid) to authenticated, service_role;

grant execute on function public.reject_share_request(uuid, text) to authenticated, service_role;

grant execute on function public.list_cash_ledger(integer) to authenticated, service_role;

commit;
