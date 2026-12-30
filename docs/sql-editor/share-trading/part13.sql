-- Maida share trading deploy part 13
-- Source: supabase/migrations/20261227100300_admin_trade_settings.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

revoke all on function public.get_admin_settings() from public, anon;

revoke all on function public.update_setting(text, jsonb) from public, anon;

grant execute on function public.get_admin_settings() to authenticated, service_role;

grant execute on function public.update_setting(text, jsonb)
    to authenticated, service_role;

commit;
