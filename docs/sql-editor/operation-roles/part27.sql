-- Maida operation roles/authorization deploy part 27
-- Source: supabase/migrations/20261223090600_service_role_table_grants.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Tables created after the baseline grant migration need explicit service_role
-- privileges. Service-role RPCs bypass RLS, but table grants still apply to
-- direct PostgREST calls made by operational tooling such as the demo seeder.
grant usage on schema public to service_role;
grant all privileges on all tables in schema public to service_role;
grant all privileges on all sequences in schema public to service_role;

alter default privileges in schema public
    grant all privileges on tables to service_role;
alter default privileges in schema public
    grant all privileges on sequences to service_role;

commit;
