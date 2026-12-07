# Security review

Review scope: read-only static review of the Maida upgrade branch and Phase 6
release workflow. No live Supabase project, production credentials, or real
member data were used.

| Finding | Severity | How reproduced | Fix | Re-test result |
| --- | --- | --- | --- | --- |
| The release job invokes `softprops/action-gh-release@v2` by a mutable tag with `contents: write`. The signing keystore and `android/key.properties` remain in the job workspace when that third-party action runs. A compromised or moved action tag could access those signing materials and publish releases. | HIGH (8/10 confidence) | Static review of `.github/workflows/app-release.yml`: workflow write permission at line 12; keystore and password-file creation at lines 54–64; third-party action invocation at line 122. | Pin the action to a verified full commit SHA. Also remove the decoded keystore and password file before invoking third-party publishing code, or isolate publication in a least-privilege job. | NOT RETESTED — finding is documented but not fixed. |

## Verification limits

- Supabase SQL tests were not run because the local Supabase CLI is unavailable.
- No deployed Supabase RLS/storage configuration or live environment was tested.
- Release-tag protections, signing secrets, and a signed AAB were not tested.
- Account-deletion data removal and retention operations were not tested.

This review is not a completed Phase 7 penetration test. The HIGH finding
remains open; do not create a release tag or publish a store AAB until it is
fixed and the required security checks are completed.
