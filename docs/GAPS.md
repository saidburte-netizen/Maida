# Launch gaps

This audit records the launch gaps visible in the current app and backend
contracts. Status is `OPEN` unless the item is explicitly marked `EXISTS`.

| Area | Gap | Evidence | Status |
| --- | --- | --- | --- |
| Account deletion | Member request, status display and secretary/admin queue exist. Queue completion records staff handling; Auth-user removal, PII cleanup and retention execution remain manual and are not verified. | Settings screen; `request_account_deletion`, `list_my_account_deletion_requests`, `list_account_deletion_requests`, `review_account_deletion_request` | PARTIAL |
| Policy links | Settings reads privacy/deletion URLs from `PRIVACY_URL` and `DELETE_URL`; deployment still needs real URLs configured. | `app/lib/core/config/app_config.dart`; `app/env/example.json`; workflow variables | PARTIAL |
| Authentication | Email/password and phone/password signup, login, password reset and signed-in change password are implemented with no OTP/captcha step. Admin staff creation, disable/reset and role-specific screens are covered by widget and SQL tests; live hosted smoke testing is tracked below. | `app/lib/features/auth`; `supabase/functions/public-signup`; `admin-create-staff`; pgTAP tests 01–26 | IMPLEMENTED / HOSTED SMOKE PENDING |
| Profile | Settings updates only full name, email, town and occupation through an authenticated self-service RPC; role, status and verification fields are not editable. Live backend behavior is untested. | Settings screen; `ProfileRepository`; `update_my_profile` | IMPLEMENTED / NOT TESTED |
| Support and About | Settings has a configured email action and shows package version/build. Support email remains a deployment variable. | `app/lib/features/settings/presentation/settings_screen.dart`; `AppConfig` | PARTIAL |
| Blocked account | A rejected/suspended account-status screen and route already exist. | `app/lib/features/registration/presentation/account_status_screen.dart`; `/account-status` | EXISTS |
| List states | Loading, empty, retry and error treatments vary; several errors have no retry and some lists show only a spinner. | Member shares, staff queues, registration status | OPEN |
| Feature coverage | Courses, announcements, liquidity pools and notifications have no member-facing routes/screens. | Current feature folders and router | OPEN |
| Accessibility and regression evidence | Golden tests now cover Login, Splash, Dashboard, My shares and Staff dashboard at 360×800. Before/after device captures and runtime accessibility/font-scale verification still need an emulator. | `app/test/goldens`; local device availability | PARTIAL |
| Error/cache policy | Central failure mapping, localized messages, global error boundary and privacy-safe Sentry reporting are in place; retry states vary by screen. The share-state TTL is enforced, but offline writes lack a client outbox and are not consistently gated. Account deletion/cache erasure is not wired to completion. | `app/lib/core/errors`; `app/lib/core/cache`; write screens | PARTIAL |
| CI/release | PR CI now runs format check, `flutter analyze --no-fatal-infos`, tests and coverage with pub/Gradle caches. Release workflow obfuscates, emits symbols, derives version/build number and uploads/attaches signed artifacts. | `.github/workflows/app-ci.yml`; `.github/workflows/app-release.yml` | PARTIAL |
| Security/release | Disposable-database SQL/RLS tests, APK secret inspection, signed AAB and release checks have not been run. | Supabase CLI/device/signing configuration unavailable locally | OPEN |

These are tracked implementation and verification gaps, not claims that the
corresponding user flows have passed.
