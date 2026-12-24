# Maida SACCO app architecture

## Layers and state

The mobile client is Flutter/Dart under `app/lib`. `core/` contains app
configuration, routing, theme, localization, network access, cache, errors and
shared widgets. Each feature is split into `domain/` (models and repository
interfaces), `data/` (Supabase or fake implementations) and `presentation/`
(Riverpod providers/controllers and screens). `main.dart` initializes Hive,
Supabase Auth, the global Flutter error handlers and optional Sentry; `app.dart`
assembles localization, theme and the router.

Riverpod owns auth/profile streams, settings, feature repositories and
async-loading state. Supabase repositories call RPCs rather than writing
business tables directly. Fake repositories are used by tests.

## Routing, auth and roles

The router starts at `/splash`. Public setup routes are `/language`,
`/onboarding` and `/login`; registration uses `/register` and `/under-review`,
with rejected or suspended accounts sent to `/account-status`. The signed-in
shell exposes `/home`, `/my-shares` (including `/my-shares/request`),
`/settings`, and `/staff` for staff profiles.

Redirect rules live in `core/router/app_router.dart`: signed-out users complete
language/onboarding gates before login; signed-in staff skip member registration
and review redirects; draft members go to registration, pending-review members
to under-review, rejected/suspended members to account status, and verified
members to the shell. The database, not client routing, is authoritative for
authorization.

Supabase Auth supplies the user UUID (`auth.uid()`). An auth trigger creates a
draft `members` row. Profile-password signup/login and Google sign-in are implemented; Settings can change an
authenticated user's password, but password sign-in and recovery are not
implemented. Roles come from `staff_roles` and include
secretary, treasurer, board chair, control committee and admin. Control
committee access is read-only.

## Supabase data and write flow

The schema is managed by ordered SQL migrations in `supabase/migrations/`.
Core tables include `members`, `staff_roles`, `app_settings`, `valuation_policies`,
`share_state`, `share_requests`, `member_holdings`, `share_ledger`,
`cash_ledger`, `share_snapshots`, `approvals`, `audit_log`, `outbox_events`,
`idempotency_keys`, integration API tables, and versioned KYC tables.

RLS is enabled on application tables. `anon` and `authenticated` have no direct
table write grants; members read their own rows and approved aggregates, while
staff reads are role-limited. Writes use authenticated RPCs such as
`complete_registration`, `request_share_purchase`, `review_member`,
`confirm_share_purchase`, `set_offer_price`, `approve_pending`,
`post_cash_entry`, and `update_my_profile`. The profile RPC only changes
full name, email, town and occupation for `auth.uid()`; it does not accept role,
status or verification fields. RPCs enforce auth, verification and role
requirements. Security-definer functions set a restricted `search_path`.
Account deletion uses a private `account_deletion_requests` table and member-
or staff-scoped RPCs. The app records the request and its staff review status;
staff must perform the required identity-data removal outside these RPCs before
marking it complete. The request RPC does not delete the Auth user or profile.

The additive KYC migration `20261208120000_kyc_submissions.sql` creates
`kyc_submissions`, `members_kyc_profile`, `kyc_documents`, and configurable
`kyc_id_types`. Drafts are versioned; only the member's own KYC rows are
directly readable, while writes use `save_registration_draft`,
`register_kyc_document`, `submit_registration`, `review_document`,
`decide_registration`, and `withdraw_submission`. The server validates age,
verified phone, consent, required document types, uploaded-object MIME/size
metadata, and request sizes. An approval guard prevents the legacy
`review_member` RPC from verifying a member without an approved KYC submission.
The additive migration `20261208153000_kyc_resubmission_pending_documents.sql`
preserves approved and still-pending documents when a new version follows
`needs_changes`; rejected documents are not copied. The client flow for
re-uploading only the rejected document remains incomplete.

Secretary and admin roles can use `get_review_queue` and
`get_submission_detail`; opening details writes an audit row. The
`kyc-submission-detail` Edge Function creates 60-second signed URLs using the
service role after the authenticated detail RPC succeeds. A restrictive
Storage policy prevents reviewers from reading other members' files directly.
The staff secretary tab calls this queue and detail endpoint, and sends
document and registration decisions through the role-checked RPCs. The member
status timeline and per-document status/reason display are wired;
member notifications and the document-only resubmission action are not.
Actual byte-level image sniffing remains to be implemented.
The registration screen currently saves the structured KYC draft and ID front
and back. It does not submit applications: liveness capture and consent
submission, notifications, and end-to-end deploy verification are not
implemented. Assisted liveness must not be described as certified biometric
verification.

Financial changes append rows to the share/cash ledgers. Ledger, snapshots and
audit rows have update/delete guards; corrections are linked reversal entries.
Sensitive changes create pending `approvals`; a different eligible staff user
must approve them, and self-approval is rejected. Write operations use UUID
idempotency keys bound to the actor and operation; the stored response is
returned on replay. `outbox_events` records work for the service-role
dispatcher. See [the v1 contract](./CONTRACT.md); do not change its RPC shapes,
error codes or JSON fields as part of client work.

## Cache and invalidation

| Feature data | Persistence and TTL | Invalidation |
| --- | --- | --- |
| Share state/value | Per-user Hive box; 60 seconds fresh, up to 24 hours stale. Future-dated, expired and version-regressed entries are ignored. | Manual refresh, realtime update, 30-second polling fallback, and staff mutations. |
| Share history, holdings, purchase requests, profile, staff queues | Riverpod memory only; no persistent TTL. | Provider invalidation after corresponding write or auth/profile changes. |
| KYC draft and document metadata | Server-side versioned draft and private Storage object; text autosave/resume and uploaded-document status restore are wired. | New KYC version after requested changes; approved/pending documents are retained, but rejected-document UI and local upload retry are not implemented. |
| Language/onboarding preferences | Separate local settings boxes; survive sign-out. | Updated by settings/onboarding actions. |

`CacheManager` names authenticated-user boxes with that user's ID. Sign-out
closes and deletes all registered user cache boxes. The share-state UI marks
stale/offline figures and offers refresh; an error does not present an old
figure as current. Purchase requests are disabled when connectivity reports
offline and use server idempotency keys while online. There is not yet a
client-side offline write outbox or a consistent offline gate for every
write-capable screen. An account-deletion request does not delete the Auth user
or wipe its local cache; actual deletion/cache erasure needs a separately
verified completion flow.

Settings exposes configured privacy and
account-deletion URLs, support email, package version/build, password change,
profile editing, and an account-deletion request status. Staff can process the
deletion request queue with explicit status transitions. Staff actions
invalidate affected share state,
history, holdings, balance checks and audit data; purchase, approval and member
review flows invalidate their corresponding queues. Registration refreshes the
profile. Sign-out wipes registered user cache boxes. Never treat cached
financial values as current without checking their age/version.

## Errors and privacy

`AppFailure` is the client failure model. `FailureMapper` converts socket,
timeout, auth, PostgREST and validation failures; `failure_l10n.dart` maps them
to localized messages. Screens use `AppErrorView` for friendly retry states.
Unhandled Flutter, platform and zone errors go through `ErrorReporter`, which
logs and reports the mapped failure rather than raw exception text. Sentry is
opt-in through `SENTRY_DSN`, with default PII collection disabled. No member
names, contact details, identity images, tokens or request payloads should be
added to telemetry.

## Environments, CI and release

The app reads `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SENTRY_DSN` and `APP_ENV`
from Dart defines. `PRIVACY_URL`, `DELETE_URL` and `SUPPORT_EMAIL` are optional
deployment configuration values. Local builds can supply non-secret test values directly;
`app/env/example.json` contains placeholder values for local build checks. CI
and release workflows generate ignored `env/prod.json` from GitHub Actions
secrets and reject a missing or placeholder Supabase URL. Only the public anon
key belongs in the client; never embed a service-role key.

`.github/workflows/app-ci.yml` runs on every pull request, caches pub/Gradle
dependencies, generates localizations, checks formatting, runs Flutter tests
and builds a debug APK; it intentionally does not run `flutter analyze`.
`.github/workflows/app-release.yml` runs for `v*` tags, derives the build name
from the tag and build number from the Actions run, obfuscates and signs an
Android App Bundle, uploads symbols and the AAB as artifacts, and attaches
both to a GitHub Release. A signed store release requires valid repository
secrets. The database workflows and `docs/DEV_SETUP.md` describe SQL tests and
backend deployment.

## Adding a feature

1. Define feature models and a repository interface under
   `app/lib/features/<feature>/domain/`.
2. Implement the repository under `data/`; use Supabase RPCs and preserve the
   shared contract, with a fake implementation for isolated tests.
3. Add Riverpod providers/controllers and accessible loading, empty, error and
   retry states under `presentation/`.
4. Add localization keys to every ARB locale and regenerate localization code.
5. If backend behavior is needed, add a migration and pgTAP coverage; use
   explicit RLS/grants and append-only/idempotent RPC patterns.
6. Add focused tests, format `lib`, `test` and `integration_test`, and verify
   the relevant CI/build path.

```mermaid
flowchart TD
  A[Launch] --> B[Language and onboarding]
  B --> C[Supabase Auth: password or Google]
  C --> D{Profile status}
  D -->|draft| E[Save versioned KYC draft]
  E --> F[Upload ID front, back and selfie]
  F --> G[Submit with consent and idempotency key]
  G --> H[Pending KYC review]
  H --> I[Reviewer views audited 60-second signed URLs]
  I --> J[Review documents and decide registration]
  J -->|approved| K[verified]
  J -->|rejected| L[Account status]
  J -->|needs changes| E
  K --> M[Home and member features]
  D -->|staff role| N[Home with Staff tab]
```
