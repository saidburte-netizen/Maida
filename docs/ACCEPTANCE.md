# Acceptance Checklist

Status is evidence-based. Do not mark PASS without reproducible evidence.

| # | Check | Status | Evidence |
|---|---|---|---|
| 1 | Member registration flow (phone -> OTP -> profile -> ID upload -> consent -> under review) | FAIL | UI/screens scaffolded; not end-to-end verified in this environment (Flutter/Supabase not installed). |
| 2 | OTP wrong/expired/resend limit handled | FAIL | Error mapping and UI states scaffolded; runtime verification pending. |
| 3 | Share value updates after purchase confirmation | FAIL | Contract/models/controllers scaffolded; requires running Supabase + app integration. |
| 4 | Redemption flow with approval | FAIL | Staff/domain interfaces scaffolded; backend RPC/integration pending runtime verification. |
| 5 | Price change with approval | FAIL | Interface and UI placeholders scaffolded; runtime verification pending. |
| 6 | Offline/stale share state behavior | FAIL | CachePolicy unit tests planned/scaffolded; full device/offline verification pending. |
| 7 | Role gating for staff screens/actions | FAIL | Router/domain role checks scaffolded; runtime verification pending. |
| 8 | Language switch (en/am/om) | FAIL | ARB/l10n scaffolded; human review and runtime verification pending. |
| 9 | Logout wipes cache | FAIL | Cache clear hook scaffolded; runtime verification pending. |
| 10 | `flutter analyze` zero warnings | PASS | Local Flutter 3.50.1 (Dart 3.14.0, linux-arm64): `flutter analyze` reported `No issues found!` on 2026-12-04. |
| 11 | `dart format` clean | PASS | Local Flutter 3.50.1: `dart format --output=none --set-exit-if-changed lib test integration_test` formatted 116 files, 0 changed on 2026-12-04. |
| 12 | App unit/widget/golden/integration tests pass | FAIL | Local `flutter test` passed all 25 tests on 2026-12-04, including 3 pool-screen widget tests. Golden and Supabase-backed integration suites are not yet present. |
| 13 | Supabase migrations apply cleanly | PASS | [DB CI run 47120234598](https://github.com/saidburte-netizen/Maida/actions/runs/47120234598): `supabase db reset` from `supabase/migrations/` plus seed, `supabase db lint --level warning`, pgTAP, and the `v0.1.0` upgrade path all passed. |
| 14 | `check_balances()` clean after randomized test | PASS | [DB CI run 47120234598](https://github.com/saidburte-netizen/Maida/actions/runs/47120234598): 500 randomized operations, concurrency and double-confirm races, independent BigInt ledger/holdings/snapshot recomputation, and empty `check_balances()` after the run; `smoke_check()` reported healthy. |

## Local verification (2026-12-04)

Flutter 3.50.1 (Dart 3.14.0) was run locally on linux-arm64 with PostgreSQL 16
and Supabase auth/storage stubs:

- `flutter analyze` — `No issues found!`
- `dart format --output=none --set-exit-if-changed lib test integration_test` — 0 changed
- `flutter test` — all 25 tests passed, including 3 pool-screen widget tests
- pgTAP `01_schema_and_invariants.sql` through
  `15_profile_and_access_contract.sql` — all passed, including the new
  notifications/announcements, KYC, courses, pool-disbursement and
  profile/access tests.
- Edge Functions with Deno 2.9.8 — `deno fmt --check`, `deno lint`,
  `deno check` and `deno test` all passed; 17 shared-function tests passed.
- `flutter_launcher_icons` and `flutter_native_splash:create` regenerated the
  Android and iOS assets with no image or launch-screen differences; only
  `Info.plist` indentation changed.

## Environment limitations

The local build environment still lacks the Android SDK and Docker, and no
Supabase project credentials are available, so end-to-end device, Edge
Function and SMS checks remain unverified. Backend migration CI evidence is
linked in rows 13 and 14.
