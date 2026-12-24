# Maida SACCO

Maida SACCO is a member-owned, interest-free savings and financing cooperative in
Ethiopia. This monorepo contains:

- `app/` — Flutter mobile app (Android first, iOS-ready)
- `supabase/` — Supabase backend (migrations, tests, Edge Functions)
- `scripts/` — regression, upgrade and local database tooling
- `docs/` — shared contract, setup, rollout, and review docs

## Product scope (v1)
- Current share value and share-state transparency
- Member registration and staff sign-in with email/password; established phone accounts can use phone/password
- Role-gated staff operations (confirm purchases, cash entries, approvals, member review, balance check)
- Auditable, append-only financial ledgers
- Read-only integration API and signed outbox events

## Repository layout
```text
app/                 Flutter application
supabase/
  config.toml        local Supabase settings (password auth, storage)
  seed.sql           local-only seed (never deployed to production)
  migrations/        forward-only schema, RPCs, RLS, storage
  tests/             pgTAP suites + shared fixtures
  functions/         api-v1, outbox-dispatcher, shared helpers/tests
scripts/
  sql/               native-Postgres shim and API-client helper
  regression/        Node concurrency/randomized ledger tests
  upgrade-test.sh    baseline-tag upgrade verification
docs/                contract, setup, acceptance, rollback, API docs
.github/workflows/   CI/CD
```

## Backend

The backend implements SHARED CONTRACT v1:

- **Money-safe share accounting** — offer price, authorized/sold shares, pooled
  cash, net other assets, NAV, per-member holdings and an append-only share
  ledger. Money crosses the API boundary as decimal strings with two places.
- **Purchases** — verified members request shares; secretary/treasurer/admin
  confirms cash received (exactly shares × current offer price) and issues
  shares atomically.
- **Redemptions** — staff request, board chair/admin approve at the NAV in force
  when approval executes.
- **Maker-checker approvals** — price changes, authorized-share changes,
  valuation adjustments, large cash outflows, redemptions and ledger reversals.
  A requester can never approve their own request.
- **Append-only ledgers** — `share_ledger`, `cash_ledger`, `share_snapshots` and
  `audit_log` reject UPDATE/DELETE via triggers; corrections are reverse entries.
- **RLS everywhere** — clients see only their own rows; direct writes are denied;
  staff access follows `staff_roles`; the control committee is read-only.
- **Private ID storage** — the `member-ids` bucket with per-member folder
  policies, never public URLs.
- **Auth** — password-only signup/sign-in/password reset for confirmed
  email/password accounts, with phone/password supported for existing phone
  identities. No OTP, captcha or email confirmation step is required. Staff
  accounts are auto-confirmed and created atomically through the admin staff
  function; disabled staff lose privileges and are signed out.
- **Idempotency** — every money-moving RPC takes a UUID key and replays the
  original response instead of double-posting.
- **Integration API** — key-hashed, scoped, rate-limited read API in
  `supabase/functions/api-v1`.
- **Outbox** — transactionally written events plus a `SKIP LOCKED` dispatcher
  with exponential backoff and HMAC-signed webhooks.
- **Tests and CI** — pgTAP contract/RLS/append-only suites, a 500-operation
  randomized regression with independent ledger recomputation, an upgrade-path
  test, Deno unit tests, SQL lint, and staging/production deploy workflows.

See [`docs/CONTRACT.md`](docs/CONTRACT.md) for RPC names, JSON shapes, money and
time conventions, and stable error prefixes.

## Quick start
### App
See [`app/README.md`](app/README.md) and [`docs/DEV_SETUP.md`](docs/DEV_SETUP.md).

### Backend
With Docker:

```bash
supabase start
supabase db reset
supabase test db
```

Without Docker, use the native PostgreSQL fallback in
[`docs/DEV_SETUP.md`](docs/DEV_SETUP.md#native-postgresql-fallback-no-docker).

The local seed admin is phone `251900000001`, password `local-dev-only`.
It exists only for local development and signs in with phone + password.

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
deno check supabase/functions/api-v1/index.ts supabase/functions/outbox-dispatcher/index.ts \
  supabase/functions/kyc-submission-detail/index.ts supabase/functions/kyc-signed-url/index.ts \
  supabase/functions/public-signup/index.ts supabase/functions/admin-create-staff/index.ts

# Upgrade path (after tagging the foundation commit v0.1.0)
./scripts/upgrade-test.sh
```

The regression runner deliberately truncates transactional tables. It refuses
any database whose name does not end in `_test` unless
`ALLOW_NON_TEST_DB=1` is set.

## Deploy

- `app-ci.yml`: analyze, format, tests, coverage, debug APK.
- `db-ci.yml`: lint, pgTAP, regression, upgrade and Deno checks on every PR.
- `db-deploy.yml`: manual/tag-driven, links the Supabase project with
  `SUPABASE_ACCESS_TOKEN`/`SUPABASE_PROJECT_ID`, and runs `supabase db push`.
  The `production` GitHub environment should require a reviewer.
- Migrations are forward-only. Read [`docs/ROLLBACK.md`](docs/ROLLBACK.md)
  before deploying anything that touches ledgers.

## Contract and open decisions

The client contract is [`docs/CONTRACT.md`](docs/CONTRACT.md). It records the
RPC names, JSON shapes, money/time conventions, error prefixes, and the
decisions still needed from the board/operations:

1. Optional SMS notification provider, sender ID and billing (not used for authentication).
2. Confirmed authorized share capital (launch default 100,000).
3. Cash approval threshold (launch default 10,000 ETB).
4. Sign-off on the `nav_v1` valuation formula.
5. Whether confirmation should lock the request-time offer price.
6. Whether overpayment/partial payment is allowed (v1 requires exact cash).
7. Whether redemption quotes should be firm and time-limited.

## Security
- Never commit secrets, keystores, real env files or a GitHub token.
- Money is never represented as floating point.
- All balance changes go through backend RPCs in transactions.
- RLS is enabled on every table.

## Status

Backend verification evidence is tracked in
[`docs/ACCEPTANCE.md`](docs/ACCEPTANCE.md). The app is a separate deliverable;
its runtime checks require a provisioned Flutter/Android environment.
