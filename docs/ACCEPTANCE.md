> Historical pre-password audit: OTP, captcha and email-confirmation steps listed below are superseded by the password-only auth flow. See README/CONTRACT/GAPS for current behavior.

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
| 10 | `flutter analyze` zero warnings | PASS | Local Flutter 3.50.1 (Dart 3.14.0, linux-arm64): `flutter analyze` reported `No issues found!` on 2026-12-05. |
| 11 | `dart format` clean | PASS | Local Flutter 3.50.1: `dart format` is clean for `lib` and `test` on 2026-12-05. |
| 12 | App unit/widget/golden/integration tests pass | FAIL | Local `flutter test` passed all 32 tests on 2026-12-05, including annual-results and audited-share-value widget tests. Golden and Supabase-backed integration suites are not yet present. |
| 13 | Supabase migrations apply cleanly | PASS | [DB CI run 47120234598](https://github.com/saidburte-netizen/Maida/actions/runs/47120234598): `supabase db reset` from `supabase/migrations/` plus seed, `supabase db lint --level warning`, pgTAP, and the `v0.1.0` upgrade path all passed. |
| 14 | `check_balances()` clean after randomized test | PASS | [DB CI run 47120234598](https://github.com/saidburte-netizen/Maida/actions/runs/47120234598): 500 randomized operations, concurrency and double-confirm races, independent BigInt ledger/holdings/snapshot recomputation, and empty `check_balances()` after the run; `smoke_check()` reported healthy. |
| 15 | Audited annual results, EPS/VPS, automatic valuation | PASS | Local PostgreSQL 16 on 2026-12-05: `supabase/tests/01` through `16` passed after applying `20261205120000_annual_results_valuation.sql` part-by-part; `16_annual_results_valuation.sql` covers authorized and sold bases, zero shares, negative net assets, automatic VPS, unchanged offer price, skip notifications, append-only rows, idempotent replay and staff listing. |

## Local verification (2026-12-05)

Flutter 3.50.1 (Dart 3.14.0) was run locally on linux-arm64 with PostgreSQL 16
and Supabase auth/storage stubs:

- `flutter analyze` — `No issues found!`
- `dart format` — clean for `lib` and `test`
- `flutter test` — all 32 tests passed, including annual-results and
  audited-share-value widget tests
- pgTAP `01_schema_and_invariants.sql` through
  `16_annual_results_valuation.sql` — all passed, including the new
  notifications/announcements, KYC, courses, pool-disbursement,
  profile/access and audited-valuation tests.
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
