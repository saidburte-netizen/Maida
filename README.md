# Maida SACCO — Supabase backend

Backend for the Maida SACCO shares and savings app. It provides the PostgreSQL
schema, RLS, append-only ledgers, maker-checker approvals, RPCs used by the
mobile app, a read-only integration API, an outbox dispatcher, and the full test
and deploy pipeline.

The Expo/app code is a separate deliverable. This repository’s backend changes
live in `supabase/`, `scripts/`, `docs/` and `.github/workflows/`.

## What is implemented

- **Money-safe share accounting** — offer price, authorized/sold shares, pooled
  cash, net other assets, NAV, per-member holdings and an append-only share
  ledger. All money crosses the API boundary as decimal strings with two places.
- **Purchases** — verified member requests shares; secretary/treasurer/admin
  confirms cash received (must equal shares × current offer price) and issues
  shares atomically.
- **Redemptions** — staff request, board chair/admin approve at the NAV in force
  when the approval executes.
- **Maker-checker approvals** — price changes, authorized-share changes,
  valuation adjustments, large cash outflows, redemptions and ledger reversals.
  A requester can never approve their own request.
- **Append-only ledgers** — `share_ledger`, `cash_ledger`, `share_snapshots` and
  `audit_log` reject UPDATE/DELETE via triggers; corrections are reverse entries.
- **RLS everywhere** — clients see only their own rows; direct writes are denied;
  staff access follows `staff_roles`; the control committee is read-only.
- **Private ID storage** — the `member-ids` bucket with per-member folder
  policies, never public URLs.
- **Auth** — phone OTP settings (6 digits, 5-minute expiry, resend throttle),
  local-only test numbers, email fallback disabled by default.
- **Idempotency** — every money-moving RPC takes a UUID key and replays the
  original response instead of double-posting.
- **Integration API** — key-hashed, scoped, rate-limited read API in
  `supabase/functions/api-v1`.
- **Outbox** — transactionally written events plus a `SKIP LOCKED` dispatcher
  with exponential backoff and HMAC-signed webhooks.
- **Tests and CI** — pgTAP contract/RLS/append-only suites, a 500-operation
  randomized regression with independent ledger recomputation, an upgrade-path
  test, Deno unit tests, SQL lint, and staging/production deploy workflows.

## Layout

```
supabase/
  config.toml                 local Supabase settings (OTP, storage, auth)
  seed.sql                    local-only seed (never deployed to production)
  migrations/                 forward-only schema, RPCs, RLS, storage
  tests/                      pgTAP suites + shared fixtures
  functions/
    api-v1/                   read-only integration API
    outbox-dispatcher/        webhook delivery worker
    _shared/                  pure helpers + Deno tests
scripts/
  sql/bootstrap-supabase-shim.sql   native-Postgres/Supabase shim
  sql/create-api-client.sql         hash + upsert an API client
  regression/                       Node concurrency/randomized ledger tests
  upgrade-test.sh                   baseline-tag upgrade verification
docs/
  CONTRACT.md                 SHARED CONTRACT v1 (RPCs, shapes, errors)
  openapi.yaml                integration API
  DEV_SETUP.md                local setup and verification
  ROLLBACK.md                 recovery and per-migration notes
  SMS_PROVIDER.md             provider decision and security checklist
```

## Quick start

With Docker:

```bash
supabase start
supabase db reset
supabase test db
```

Without Docker, use the native PostgreSQL fallback in
[`docs/DEV_SETUP.md`](docs/DEV_SETUP.md#native-postgresql-fallback-no-docker).

The local seed admin is phone `251900000001`, OTP `123456`, password
`local-dev-only`. It exists only for local development.

## Verification

```bash
# SQL contract, RLS, append-only and shape tests (fresh database)
supabase db reset && supabase test db

# Concurrency + 500 randomized operations + independent recomputation
cd scripts/regression && npm ci
PGHOST=127.0.0.1 PGPORT=54322 PGUSER=postgres PGPASSWORD=postgres \
  PGDATABASE=postgres ALLOW_NON_TEST_DB=1 node index.mjs

# Edge Function helpers
deno test --allow-env supabase/functions/_shared
deno check supabase/functions/api-v1/index.ts supabase/functions/outbox-dispatcher/index.ts

# Upgrade path (after tagging the foundation commit v0.1.0)
./scripts/upgrade-test.sh
```

The regression runner deliberately truncates transactional tables. It refuses
any database whose name does not end in `_test` unless
`ALLOW_NON_TEST_DB=1` is set.

## Deploy

- `db-ci.yml` runs lint, pgTAP, regression and Deno tests on every PR.
- `db-deploy.yml` is manual/tag-driven, links the Supabase project with
  `SUPABASE_ACCESS_TOKEN`/`SUPABASE_PROJECT_ID`, and runs `supabase db push`.
  The `production` GitHub environment should require a reviewer.
- Migrations are forward-only. Read [`docs/ROLLBACK.md`](docs/ROLLBACK.md)
  before deploying anything that touches ledgers.

## Contract and open decisions

The client contract is [`docs/CONTRACT.md`](docs/CONTRACT.md). It records the
RPC names, JSON shapes, money/time conventions, error prefixes, and the
decisions still needed from the board/operations:

1. SMS provider, sender ID and billing.
2. Confirmed authorized share capital (launch default 100,000).
3. Cash approval threshold (launch default 10,000 ETB).
4. Sign-off on the `nav_v1` valuation formula.
5. Whether confirmation should lock the request-time offer price.
6. Whether overpayment/partial payment is allowed (v1 requires exact cash).
7. Whether redemption quotes should be firm and time-limited.

## Security

Never commit the Supabase service-role key, API keys, SMS credentials, database
passwords or a GitHub token. Secrets belong in the Supabase project secret store
or GitHub environment secrets. See
[`docs/DEV_SETUP.md`](docs/DEV_SETUP.md#production-secrets).
