# Maida SACCO

Maida SACCO is a member-owned, interest-free savings and financing cooperative in Ethiopia. This monorepo contains:

- `app/` - Flutter mobile app (Android first, iOS-ready)
- `supabase/` - Supabase backend (migrations, tests, edge functions)
- `docs/` - shared contract, setup, rollout, and review docs

## Product scope (v1)
- Current share value and share-state transparency
- Member registration with phone OTP
- Role-gated staff operations (confirm purchases, cash entries, approvals, member review, balance check)
- Auditable, append-only financial ledgers

## Repository layout
```text
app/                 Flutter application
supabase/            Supabase migrations, seed, tests, functions
docs/                Contract, setup, acceptance, rollback, API docs
.github/workflows/   CI/CD
```

## Quick start
### App
See [`app/README.md`](app/README.md) and [`docs/DEV_SETUP.md`](docs/DEV_SETUP.md).

### Backend
See [`docs/DEV_SETUP.md`](docs/DEV_SETUP.md).

## Contract
The Flutter app and Supabase backend must follow [`docs/CONTRACT.md`](docs/CONTRACT.md). Names, RPCs, error codes, and money formats are stable contract v1.

## Security
- Never commit secrets, keystores, or real env files.
- Money is never represented as floating point.
- All balance changes go through backend RPCs in transactions.
- RLS is enabled on every table.

## CI
- `app-ci.yml`: analyze, format, tests, coverage, debug APK
- `db-ci.yml`: supabase start/reset/lint/test, drift check, edge function checks
- `db-deploy.yml`: staging/production deploy with smoke tests

## Status
This repository was scaffolded and implemented as a working baseline. See [`docs/ACCEPTANCE.md`](docs/ACCEPTANCE.md) for verification status and open gaps.
