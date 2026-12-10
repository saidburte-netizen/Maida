# Security review

Review scope: read-only static review of the Maida upgrade branch and Phase 6
release workflow. No live Supabase project, production credentials, or real
member data were used.

| Finding | Severity | How reproduced | Fix | Re-test result |
| --- | --- | --- | --- | --- |
| The release job invoked `softprops/action-gh-release@v2` by a mutable tag with `contents: write`. The signing keystore and `android/key.properties` remained in the job workspace when that third-party action ran. A compromised or moved action tag could access those signing materials and publish releases. | HIGH (8/10 confidence; mitigated) | Static review of `.github/workflows/app-release.yml` before commit `503f100`. | Replaced the publisher with GitHub CLI in a separate `contents: write` job; the build job is read-only, all external actions are pinned to full commit SHAs, and the signing keystore/password file are removed before artifact upload. | Static workflow syntax check and merged PR App CI/DB CI passed. The signed release path has not run; retain as a verification item until a controlled release dry-run. |

## Verification limits

- Supabase SQL tests were not run because the local Supabase CLI is unavailable.
- No deployed Supabase RLS/storage configuration or live environment was tested.
- Release-tag protections, signing secrets, and a signed AAB were not tested.
- Account-deletion data removal and retention operations were not tested.

This review is not a completed Phase 7 penetration test. The release workflow
mitigation passed the project's CI, but a signed release dry-run and the
remaining KYC security checks are outstanding. Do not create a release tag or
publish a store AAB until required security checks are completed.
