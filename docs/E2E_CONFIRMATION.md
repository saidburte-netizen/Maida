# End-to-end functionality confirmation

The complete automated Flutter test suite ran, but no live/staging Supabase
project, test-member credentials, or Android emulator was available. Therefore
no user journey below is marked PASS. Unit tests and a compile-only APK build
are not evidence of an end-to-end result. No real member data was used.

| Journey | Steps | Expected | Result | Evidence |
| --- | --- | --- | --- | --- |
| Sign up | Start sign-up, receive OTP, verify | Auth user and draft profile are created | NOT TESTED | Requires Supabase Auth test configuration |
| Sign in — password | Enter credentials and submit | Valid credentials open the signed-in flow | FAIL | No password form or password sign-in method in the current login screen/repository |
| Sign in — OTP | Request and verify phone OTP | Authenticated session opens the correct profile route | NOT TESTED | Requires a local/test Auth service and test OTP |
| Sign in — Google | Complete Google OAuth | Authenticated session opens the correct profile route | NOT TESTED | Requires provider credentials and an Android callback-capable device |
| Forgot password | Request recovery and set a new password | Recovery completes without exposing account details | FAIL | No recovery screen or recovery route is implemented |
| Registration with ID photo | Complete the KYC profile, upload ID front/back and liveness selfie, consent, submit | Private documents upload and a pending-review profile is created | NOT TESTED | Screen remains on the legacy single-photo flow; KYC draft/upload/submit controller operations have focused unit tests, but no live Storage/Auth test |
| Pending review | Sign in as a submitted applicant | Under-review status and refresh are shown | NOT TESTED | Requires database state fixture |
| Staff approves/rejects KYC | Sign in as staff and decide each test member | Status changes once; maker cannot self-review | NOT TESTED | KYC review RPCs exist in the additive migration; review queue/detail UI is not implemented and database CI is still running |
| Verified member home | Sign in as approved member | Share dashboard and member tabs load | NOT TESTED | Requires Auth, seeded database and device |
| Request to buy shares | Submit a positive share quantity | One pending idempotent request is shown | NOT TESTED | Requires database-backed verified member |
| Approve purchase and post ledger | Staff confirms a request | Approval and ledger entries are consistent and unique | NOT TESTED | Requires database and two test staff identities |
| Share value and sold/remaining update | Refresh after an approved purchase | Value and share counts match database state | NOT TESTED | Requires database-backed purchase flow |
| Courses — list, enroll, staff manage | Open courses, enroll, manage as staff | Course catalog and role-checked enrollment work | FAIL | No course feature, route, or migration is present |
| Announcements | Staff publishes; member opens announcement | Published content is readable to members | FAIL | No announcement feature, route, or migration is present |
| Liquidity pools | Open and use a pool | Pool data and actions are role-safe | FAIL | No liquidity-pool feature, route, or migration is present |
| Notifications | Trigger and open an in-app notification | Relevant event appears without leaking other members' data | FAIL | No notification feature or route is present |
| Language switch | Change language in Settings | Screens update to the selected supported locale | NOT TESTED | Unit localization-key tests exist; UI journey not run |
| Sign out | Confirm sign out | Auth ends and user caches are cleared | NOT TESTED | Settings flow exists; no authenticated device test |
| Edit profile | Change name, email, town or occupation in Settings | Only the signed-in member's editable fields change | NOT TESTED | `update_my_profile` and Settings form added; local SQL test not run |
| Change password | Enter and confirm a new password in Settings | Auth updates password and reports errors safely | NOT TESTED | Auth repository method and Settings form added; requires a Supabase Auth test account |
| Request account deletion | Submit the confirmation dialog, then check Settings | One request is recorded and its status is visible | NOT TESTED | Request/status RPCs and client UI added; SQL test not run |
| Staff processes deletion | Staff reviews request, records processing/completion or rejection | Role-checked transition is recorded; completion follows permitted data removal | NOT TESTED | Staff queue and RPC added; actual Auth/PII deletion remains manual |
| Session expiry | Expire test JWT and continue using app | Session-expired message and reauthentication flow appear | NOT TESTED | Requires controllable Auth session |
| Offline start | Launch without network after cached data exists | Cached data is visibly stale/read-only; no false current value | NOT TESTED | Requires device network control and populated cache |

## Validation performed

| Command | Result |
| --- | --- |
| `dart format lib test integration_test` (from `app/`) | PASS — 87 files formatted, no changes |
| `flutter test` (from `app/`) | PASS — 28 unit tests |
| `flutter build apk --debug --dart-define=SUPABASE_URL=https://example.supabase.co --dart-define=SUPABASE_ANON_KEY=local-test-placeholder` (from `app/`) | PASS — debug APK compiled with non-secret test values |
| `supabase test db` | NOT RUN locally — hosted Database tests PASS in [db-ci run 48071885683](https://github.com/saidburte-netizen/Maida/actions/runs/48071885683) |
| Flutter integration tests | NOT RUN — no emulator/device is connected |

The listed FAIL journeys are launch gaps and must remain open until their
features are implemented and covered by tests. The NOT TESTED journeys require
a disposable local/staging project and synthetic accounts before they can be
confirmed.

## Phase 4 follow-up validation

| Command | Result |
| --- | --- |
| `flutter test` (from `app/`) | PASS — 31 tests |
| `flutter test test/unit/auth_repository_test.dart test/unit/arb_keys_test.dart` (from `app/`) | PASS — 3 focused auth/localization tests |
| `flutter test test/unit/cache_policy_test.dart test/unit/failure_mapper_test.dart` (from `app/`) | PASS — 13 cache/failure tests |
| `flutter build apk --debug --dart-define=SUPABASE_URL=https://example.supabase.co --dart-define=SUPABASE_ANON_KEY=local-test-placeholder` with the installed Java 21 and Android SDK environment | PASS — debug APK compiled |
| `supabase test db` | NOT RUN — Supabase CLI is unavailable |

## Phase 5 follow-up validation

| Command | Result |
| --- | --- |
| `flutter test` (from `app/`) | PASS — 32 tests |
| `flutter build apk --debug --dart-define=SUPABASE_URL=https://example.supabase.co --dart-define=SUPABASE_ANON_KEY=local-test-placeholder` with the installed Java 21 and Android SDK environment | PASS — debug APK compiled |

## Phase 6 follow-up validation

| Command | Result |
| --- | --- |
| `flutter test` (from `app/`) | PASS — 37 tests, including five screen goldens |
| `flutter build apk --debug --dart-define=SUPABASE_URL=https://example.supabase.co --dart-define=SUPABASE_ANON_KEY=local-test-placeholder` with the installed Java 21 and Android SDK environment | PASS — debug APK compiled |
| App CI workflow on GitHub | PASS — [run 48071885600](https://github.com/saidburte-netizen/Maida/actions/runs/48071885600), build-test succeeded |
| Signed AAB / GitHub Release | NOT TESTED — no release tag or verified signing secrets |

## Merged KYC foundation CI evidence

| Workflow | Result | Evidence |
| --- | --- | --- |
| App CI | PASS | [run 48071885600](https://github.com/saidburte-netizen/Maida/actions/runs/48071885600) |
| SQL lint | PASS | [run 48071885683](https://github.com/saidburte-netizen/Maida/actions/runs/48071885683) |
| Edge Functions (Deno) | PASS | [run 48071885683](https://github.com/saidburte-netizen/Maida/actions/runs/48071885683) |
| Database tests, including KYC pgTAP | PASS | [run 48071885683](https://github.com/saidburte-netizen/Maida/actions/runs/48071885683) |

These are migration, test-suite, and compile/test results; they do not
constitute a live member journey or production deployment.
