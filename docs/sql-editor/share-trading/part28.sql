-- Maida share trading deploy part 28
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Helpers referenced by RLS policies.
revoke all on function public.is_share_trade_reviewer(uuid)
    from public, anon;

revoke all on function public.can_access_share_request(uuid, uuid)
    from public, anon;

revoke all on function public.share_request_id_from_path(text)
    from public, anon;

grant execute on function public.is_share_trade_reviewer(uuid)
    to authenticated, service_role;

grant execute on function public.can_access_share_request(uuid, uuid)
    to authenticated, service_role;

grant execute on function public.share_request_id_from_path(text)
    to authenticated, service_role;

commit;
