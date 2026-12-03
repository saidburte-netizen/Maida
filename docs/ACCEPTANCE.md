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
| 13 | Supabase migrations apply cleanly | FAIL | Migrations scaffolded; Supabase CLI/Docker not available in environment. |
| 14 | `check_balances()` clean after randomized test | FAIL | SQL tests scaffolded; execution pending in CI/local Supabase environment. |

## Environment limitations
This build was prepared in an environment missing Flutter/FVM, Android SDK, Docker, Supabase CLI, Deno, and GitHub CLI. Files were created and pushed; runtime verification must be completed in CI or a properly provisioned dev machine.
