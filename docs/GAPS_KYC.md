# KYC and administration gaps

## KYC implementation status

The additive migration `20261208120000_kyc_submissions.sql` defines versioned
submission/profile/document tables, self-only RLS reads, guarded draft,
submission, review and decision RPCs, and an approval guard for the legacy
member-review RPC. The `kyc-submission-detail` Edge Function audits the
authorized detail read and creates 60-second signed URLs. These changes have
not yet been deployed or run against a database.

The existing Flutter registration screen is still the legacy phone/OTP,
profile and single-ID-photo flow. The repository and controller now expose
operations for saving server-side drafts, uploading JPEG documents with SHA-256
metadata, and submitting with an idempotency key, but the screen does not call
them. The following launch requirements remain open:

- Guided five-step form, secure autosave/resume, review summary, consent and
  privacy-policy link.
- Date-of-birth/gender/address/ID fields and configurable ID type UI.
- Front/back camera or gallery capture, framing, blur/darkness checks,
  1600px/1.5MB JPEG compression, EXIF removal and safe local cleanup.
- Resumable uploads with progress, backoff, SHA-256 verification and local
  retention after network failure.
- `LivenessProvider`, live front-camera-only capture, on-device face detection,
  randomized challenges, 30-second timeout, permission rationale, fallback,
  challenge-result capture and license verification for ML Kit.
- Registration status timeline, per-document chips/reasons, one-document
  resubmission and member notifications.
- Actual byte-level image-format sniffing. The database currently checks the
  Storage object's MIME/size metadata; metadata alone does not prove file bytes
  are JPEG.
- Review-detail client for pinch zoom, rotate, side-by-side ID/selfie view,
  document actions, history and signed-URL expiry handling.
- Review-queue loading/empty/error/retry, pagination, refresh, cache
  invalidation and SLA badges.

## Administration and remaining features

- Role-aware admin home, overview counts, unified approvals inbox and member
  search/suspend/reactivate screens are not implemented.
- `role_permissions`, `has_permission`, multi-role UI, role history,
  notifications and second-admin role-change approval are not implemented.
- Share/liquidity settings, maker-checker proposals, price history and chart
  are not implemented.
- Courses, announcements, audit export and account-deletion integration into
  the unified inbox remain incomplete.
- No KYC integration tests, SQL policy matrix, upload integration tests or
  screenshot tests exist yet. Only the initial pgTAP file has been added; it
  has not been run.
- No deployment/migration has been applied to a Supabase project.
