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
| 10 | `flutter analyze` zero warnings | FAIL | Flutter not installed in environment; CI workflow configured. |
| 11 | `dart format` clean | FAIL | Flutter/Dart tooling not installed in environment; CI workflow configured. |
| 12 | App unit/widget/golden/integration tests pass | FAIL | Tests scaffolded partially; execution pending in CI/local Flutter environment. |
| 13 | Supabase migrations apply cleanly | PASS | [DB CI run 47120234598](https://github.com/saidburte-netizen/Maida/actions/runs/47120234598): `supabase db reset` from `supabase/migrations/` plus seed, `supabase db lint --level warning`, pgTAP, and the `v0.1.0` upgrade path all passed. |
| 14 | `check_balances()` clean after randomized test | PASS | [DB CI run 47120234598](https://github.com/saidburte-netizen/Maida/actions/runs/47120234598): 500 randomized operations, concurrency and double-confirm races, independent BigInt ledger/holdings/snapshot recomputation, and empty `check_balances()` after the run; `smoke_check()` reported healthy. |

## Environment limitations
The local build environment lacked Flutter/FVM, Android SDK, and Docker, so the app rows above remain unverified locally. Backend verification was executed in GitHub Actions with the Supabase CLI stack; the successful `db-ci` run is linked in rows 13 and 14.
