# Developer setup and verification

The backend is plain SQL plus two Supabase Edge Functions. The app is a separate
deliverable and is not modified by this repository’s backend work.

## Prerequisites

| Tool | Version used | Purpose |
| --- | --- | --- |
| Node.js | 20+ | regression runner |
| Deno | 2.x | Edge Function unit tests and type checks |
| Supabase CLI | 2.x/3.x | local stack, db reset, tests, deploy |
| Docker | for `supabase start` | local Postgres/Auth/Storage |
| PostgreSQL | 16 fallback | native test run without Docker |
| pgTAP / pg_prove | any recent | SQL test suite |
| sqlfluff | 4.x | migration lint |

## Quick start (Docker)

```bash
git clone https://github.com/saidburte-netizen/Maida.git
cd Maida
supabase start
supabase db reset                 # migrations + supabase/seed.sql
supabase test db                  # pgTAP suite
```

The local seed creates one verified admin:

- phone: `251900000001`
- password: `local-dev-only` (local only, never reuse)
- sign in with phone + password; OTP is disabled

## Test order matters

pgTAP tests assert a pristine launch state. The regression runner intentionally
writes data and resets transactional tables. Run them in this order, or reset
between:

```bash
supabase db reset
supabase test db

# Regression: creates its own fixtures and truncates transactional data.
# Refuses databases whose name does not end in _test unless ALLOW_NON_TEST_DB=1.
cd scripts/regression
npm ci
PGHOST=127.0.0.1 PGPORT=54322 PGUSER=postgres PGPASSWORD=postgres \
  PGDATABASE=postgres ALLOW_NON_TEST_DB=1 node index.mjs
```

`supabase test db` runs `supabase/tests/*.sql`. The shared `_fixtures.psql`
creates pgTAP in the `extensions` schema and grants schema usage to the test
roles; this is what makes `is()`/`throws_like()` visible after `set local role
authenticated`.

## Native PostgreSQL fallback (no Docker)

This is useful on machines without Docker. It uses
`scripts/sql/bootstrap-supabase-shim.sql`, which emulates the Supabase roles,
`auth.users`, `storage.objects`, realtime publication and pgTAP.

```bash
export PGHOST=/tmp/pgdata PGPORT=55432 PGUSER=postgres
initdb -D /tmp/pgdata -U postgres --auth=trust
pg_ctl -D /tmp/pgdata -o "-p 55432 -k /tmp/pgdata" -l /tmp/pgdata.log start

psql -d postgres -c "drop database if exists maida_test" \
                  -c "create database maida_test"
psql -d maida_test -f scripts/sql/bootstrap-supabase-shim.sql
for f in $(find supabase/migrations -name '*.sql' | sort); do
  psql -d maida_test -v ON_ERROR_STOP=1 -f "$f"
done
psql -d maida_test -f supabase/seed.sql

pg_prove -d maida_test supabase/tests/*.sql
```

The shim uses a `wal_level` that is sufficient for the tests but not for logical
replication; that warning is harmless locally.

## Regression runner

`scripts/regression/index.mjs` provides three layers:

1. **Concurrency** — parallel purchase requests, parallel confirmations, a race
   between two confirmations of the same request, and idempotent replay.
2. **Randomized** — 500 deterministic operations (seed `20261202`, override with
   `REGRESSION_SEED`/`REGRESSION_OPS`) through the public RPCs.
3. **Independent recomputation** — rebuilds `share_state`, per-member holdings,
   snapshots and outbox counts from append-only rows with BigInt cents in Node,
   then asserts `check_balances()` is empty.

Connection env: `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD`, `PGDATABASE`.
Safety guard: the database name must end in `_test`, or set
`ALLOW_NON_TEST_DB=1` (used only for the ephemeral CI database).

## Upgrade test

The upgrade test needs the baseline tag created on the foundation commit:

```bash
git tag v0.1.0 <foundation-commit>
./scripts/upgrade-test.sh
```

It creates three disposable databases:

- baseline: migrations from `v0.1.0` + seed
- upgraded: baseline + every migration added after the tag
- fresh: all current migrations

It asserts seeded data survived, `check_balances()` is clean, the upgraded schema
dump is identical to a fresh install, and the full pgTAP suite passes on the
upgraded database. Set `KEEP_UPGRADE_DB=1` to inspect the databases after a
failure; set `BASELINE_TAG` to test a different baseline.

## Edge Functions

```bash
deno test --allow-env supabase/functions/_shared
deno check supabase/functions/api-v1/index.ts \
           supabase/functions/outbox-dispatcher/index.ts
supabase functions serve api-v1 --env-file supabase/.env.local
supabase functions serve outbox-dispatcher --env-file supabase/.env.local
supabase functions deploy api-v1
supabase functions deploy outbox-dispatcher
```

The Edge Functions need `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`
(provided automatically by the Supabase runtime). Additional variables:

| Variable | Function | Purpose |
| --- | --- | --- |
| `OUTBOX_DISPATCH_SECRET` | outbox-dispatcher | Required `x-outbox-secret` header |
| `OUTBOX_WEBHOOK_URL` | outbox-dispatcher | Receiver URL |
| `OUTBOX_WEBHOOK_SECRET` | outbox-dispatcher | HMAC signing secret |
| `OUTBOX_BATCH_SIZE` | outbox-dispatcher | Default 50, max 200 |
| `OUTBOX_MAX_ATTEMPTS` | outbox-dispatcher | Default 10 |
| `OUTBOX_PARK_SECONDS` | outbox-dispatcher | Default 30 days |

The integration API is read-only. Endpoints and scopes are in
[`openapi.yaml`](./openapi.yaml) and [`CONTRACT.md`](./CONTRACT.md).

## Creating an API client

Never store or paste a raw API key into SQL history. Generate it first, then
hash it with the helper script:

```bash
KEY="$(openssl rand -base64 32)"
psql "$DATABASE_URL" \
  -v client_name=partner_portal \
  -v api_key="$KEY" \
  -v scopes='{read:share_state,read:history}' \
  -v rate_limit=60 \
  -f scripts/sql/create-api-client.sql
# Give $KEY to the partner once, through a secret manager.
```

Re-running with the same `client_name` rotates the key and updates scopes.

## Production secrets

Configure these in the Supabase project/GitHub environment, never in git:

| Secret | Used by |
| --- | --- |
| `SUPABASE_ACCESS_TOKEN` | CLI deploy |
| `SUPABASE_PROJECT_ID` | CLI link/deploy |
| `SUPABASE_DB_PASSWORD` | `supabase db push` |
| `SUPABASE_SERVICE_ROLE_KEY` | Edge Functions runtime (provided by Supabase) |
| `SUPABASE_ANON_KEY` | app configuration (not backend CI) |
| `OUTBOX_DISPATCH_SECRET` | dispatcher invocation |
| `OUTBOX_WEBHOOK_URL`, `OUTBOX_WEBHOOK_SECRET` | dispatcher delivery |
| SMS provider credentials | Auth hook/provider (see `SMS_PROVIDER.md`) |

Never commit `.env`, `.env.*`, service keys, API keys or the GitHub token. The
repository `.gitignore` already excludes the common names.

## Linting

```bash
pip install sqlfluff==4.5.0
sqlfluff lint supabase/migrations
```

`format_money` uses `FM9999999999999990.00`; do not “simplify” it, because the
leading `0` is required for values below one.

## Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `function is(...) does not exist` after `set local role` | The role lacks `USAGE` on the `extensions` schema. `_fixtures.psql` grants it; keep that grant. |
| pgTAP sees launch-state assertions fail | The regression runner or a manual smoke test left data behind. `supabase db reset` (or native recreate) and rerun. |
| `permission denied for table ...` | Expected: clients must use RPCs. Only `service_role` may touch operational tables. |
| `insufficient_remaining_shares` on a tiny purchase | Previous tests changed `authorized_shares`/`sold_shares`; reset the database. |
| Upgrade test cannot find `v0.1.0` | Create the tag on the foundation commit and fetch tags in CI (`fetch-depth: 0`). |
| Edge Function returns `configuration_error` | `SUPABASE_URL`/`SUPABASE_SERVICE_ROLE_KEY` are missing in the function environment. |
