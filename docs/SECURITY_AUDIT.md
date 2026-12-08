# Security audit: KYC, roles and release

| Finding | Severity | How reproduced | Fix | Re-test result |
| --- | --- | --- | --- | --- |
| Mutable third-party release action ran with release-write permission while Android signing material was present in the workspace | HIGH (mitigated) | Static review of `.github/workflows/app-release.yml`; see `SECURITY-REVIEW.md` | Replaced the publisher with GitHub CLI in a separate `contents: write` job; build job is read-only, third-party actions are pinned to full commit SHAs, and signing files are removed before artifact upload | App CI and DB CI passed on merged PR #22; static mitigation verified. Signed release workflow remains NOT TESTED because no release tag or verified signing secrets were used. |

## KYC/roles checks not tested

- Cross-member profile, submission and document reads/writes: NOT TESTED; no
  local Supabase CLI/database is available.
- Document bytes, MIME spoofing, 5MB enforcement, signed URL expiry and direct
  Storage access: NOT TESTED.
- Staff permission checks, self-review, append-only audit, idempotency replay
  and submission rate limits: NOT TESTED.
- KYC RPC anonymous execution grants: revoked in the migration; database CI
  previously found the default PUBLIC grants. The corrected migration and
  updated pgTAP assertion passed hosted database CI run
  [48071885683](https://github.com/saidburte-netizen/Maida/actions/runs/48071885683).
- Liveness spoofing, camera/image cache cleanup, screen-capture prevention and
  PII handling in telemetry: NOT TESTED; client liveness is not implemented.
- Production Supabase, production data and real member accounts were not used.

The SQL adds a restrictive Storage read policy and a role-checked detail RPC;
the Edge Function signs URLs for 60 seconds. This is implementation intent,
not a verified security claim until the migration, Edge Function and pgTAP
suite run in a test Supabase project.

## Privacy policy changes required

Before collecting KYC data, update the public policy to state:

1. The cooperative collects the front and back of a national ID, passport,
   driving licence or Kebele ID; the ID number; date of birth; gender; region,
   zone, woreda and optional kebele; and the verified phone number.
2. The app captures a live selfie and liveness challenge metadata (challenge
   types, pass/fail results, timestamps and app version) to support manual
   comparison by authorized staff. This is assisted liveness, not certified
   biometric identity verification.
3. The purposes, authorized reviewer roles, processing/storage providers,
   retention period, deletion process, member correction/resubmission rights,
   and how to contact the cooperative about an ID or selfie.
4. Whether biometric templates are created (the planned flow must state that
   it does not create one if that remains true), how signed links expire, and
   any cross-border data processing.

Do not enable KYC collection until the public policy and retention schedule
are reviewed and published.
