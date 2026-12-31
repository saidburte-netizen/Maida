-- Maida share trading deploy part 27
-- Source: supabase/migrations/20261227100400_share_trade_rpcs.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.approve_share_request(
    p_request_id uuid,
    p_idempotency_key uuid
)
returns jsonb
language sql
security definer
set search_path = public, pg_temp
as $$
    select public.approve_share_request(
        p_request_id, p_idempotency_key, null::text
    );
$$;

-- Internal helpers and role checks.
revoke all on function public.require_share_trade_reviewer()
    from public, anon, authenticated;

revoke all on function public.share_trade_request_json(
    public.share_requests, integer, text, text, text
) from public, anon, authenticated;

revoke all on function public.add_share_request_system_message(
    uuid, uuid, text, text
) from public, anon, authenticated;

-- Public RPC surface.
revoke all on function public.create_share_request(text, bigint, uuid)
    from public, anon;

revoke all on function public.list_my_share_requests(text)
    from public, anon;

revoke all on function public.get_share_request_detail(uuid)
    from public, anon;

revoke all on function public.list_share_request_messages(uuid, boolean)
    from public, anon;

revoke all on function public.send_share_request_message(uuid, text, text)
    from public, anon;

revoke all on function public.cancel_share_request(uuid)
    from public, anon;

revoke all on function public.take_share_request(uuid)
    from public, anon;

revoke all on function public.assign_share_request(uuid, uuid)
    from public, anon;

revoke all on function public.set_share_trade_reviewer(uuid, boolean)
    from public, anon;

revoke all on function public.list_share_trade_reviewers()
    from public, anon;

revoke all on function public.set_share_request_payment_reference(uuid, text)
    from public, anon;

revoke all on function public.confirm_share_request_approval(uuid)
    from public, anon;

revoke all on function public.reject_share_trade_request(uuid, text)
    from public, anon;

revoke all on function public.list_share_trade_requests(text, integer)
    from public, anon;

revoke all on function public.approve_share_request(uuid, uuid, text)
    from public, anon;

revoke all on function public.approve_share_request(uuid, uuid)
    from public, anon;

grant execute on function public.create_share_request(text, bigint, uuid)
    to authenticated, service_role;

grant execute on function public.list_my_share_requests(text)
    to authenticated, service_role;

grant execute on function public.get_share_request_detail(uuid)
    to authenticated, service_role;

grant execute on function public.list_share_request_messages(uuid, boolean)
    to authenticated, service_role;

grant execute on function public.send_share_request_message(uuid, text, text)
    to authenticated, service_role;

grant execute on function public.cancel_share_request(uuid)
    to authenticated, service_role;

grant execute on function public.take_share_request(uuid)
    to authenticated, service_role;

grant execute on function public.assign_share_request(uuid, uuid)
    to authenticated, service_role;

grant execute on function public.set_share_trade_reviewer(uuid, boolean)
    to authenticated, service_role;

grant execute on function public.list_share_trade_reviewers()
    to authenticated, service_role;

grant execute on function public.set_share_request_payment_reference(uuid, text)
    to authenticated, service_role;

grant execute on function public.confirm_share_request_approval(uuid)
    to authenticated, service_role;

grant execute on function public.reject_share_trade_request(uuid, text)
    to authenticated, service_role;

grant execute on function public.list_share_trade_requests(text, integer)
    to authenticated, service_role;

grant execute on function public.approve_share_request(uuid, uuid, text)
    to authenticated, service_role;

grant execute on function public.approve_share_request(uuid, uuid)
    to authenticated, service_role;

commit;
