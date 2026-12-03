-- Create or rotate an integration API client without ever storing the raw key.
--
-- Usage:
--   psql "$DATABASE_URL" \
--     -v client_name=partner_portal \
--     -v api_key='paste-a-32-byte-random-secret' \
--     -v scopes='{read:share_state,read:members,read:ledger}' \
--     -v rate_limit=60 \
--     -f scripts/sql/create-api-client.sql
--
-- The raw key must be generated with a CSPRNG, e.g.:
--   openssl rand -base64 32
-- Share it with the partner through a secret manager, never through git/chat.
-- Re-running the same client_name rotates the key and updates scopes.

\set ON_ERROR_STOP on

begin;

set search_path = public, extensions;

insert into public.api_clients (name, hashed_key, scopes, rate_limit_per_minute)
values (
    :'client_name',
    encode(extensions.digest(:'api_key', 'sha256'), 'hex'),
    :'scopes'::text[],
    :rate_limit
)
on conflict (name) do update
set hashed_key = excluded.hashed_key,
    scopes = excluded.scopes,
    rate_limit_per_minute = excluded.rate_limit_per_minute,
    active = true,
    updated_at = now();

select id, name, scopes, rate_limit_per_minute, active, created_at, updated_at
from public.api_clients
where name = :'client_name';

commit;
