-- Maida operation roles/authorization deploy part 25
-- Source: supabase/migrations/20261223090400_demo_seed_helpers.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

revoke all on function public.service_seed_demo_member(uuid, uuid, text, text, text, text, text)
    from public, anon, authenticated;

revoke all on function public.service_seed_demo_reviewer(uuid, uuid, text, text, text)
    from public, anon, authenticated;

revoke all on function public.service_seed_demo_pending_registration(uuid, uuid, text, text, text, uuid, jsonb)
    from public, anon, authenticated;

grant execute on function public.service_seed_demo_member(uuid, uuid, text, text, text, text, text)
    to service_role;

grant execute on function public.service_seed_demo_reviewer(uuid, uuid, text, text, text)
    to service_role;

grant execute on function public.service_seed_demo_pending_registration(uuid, uuid, text, text, text, uuid, jsonb)
    to service_role;

commit;
