# KYC and administration gaps

## KYC implementation status

The additive migration `20261208120000_kyc_submissions.sql` defines versioned
submission/profile/document tables, self-only RLS reads, guarded draft,
submission, review and decision RPCs, and an approval guard for the legacy
member-review RPC. The `kyc-submission-detail` Edge Function audits the
authorized detail read and creates 60-second signed URLs. These changes have
not yet been deployed or run against a database.

The Flutter registration screen now collects personal/address/ID details,
allows front/back ID image selection, and calls the versioned draft and upload
RPCs. It deliberately does not submit a registration because no verified
liveness capture is available; the screen tells the member this. The following
launch requirements remain open:

- The client now has navigable personal, address/work, identity-document, and
  review steps with a progress indicator. Text autosave/resume is wired;
  liveness, consent submission, and the privacy-policy link remain incomplete.
- Registration text fields and already-uploaded ID document state are saved
  server-side after edits and restored after reopening. Local image paths are
  not durable before upload completes.
- Framing guides, blur/darkness checks, per-file progress, resumable retry with
  backoff, and safe local cleanup/retention after network failure.
- `LivenessProvider`, live front-camera-only capture, on-device face detection,
  randomized challenges, 30-second timeout, permission rationale, fallback,
  challenge-result capture and license verification for ML Kit.
- Registration status timeline and per-document chips/reasons are wired.
  Migration `20261208153000_kyc_resubmission_pending_documents.sql` preserves
  approved and still-pending documents on a new version while excluding
  rejected documents; the member-facing document-only resubmission action and
  notifications remain incomplete and untested.
- Actual byte-level image-format sniffing. The database currently checks the
  Storage object's MIME/size metadata; metadata alone does not prove file bytes
  are JPEG.
- Review-detail fields/history, rotation, side-by-side image comparison, and
  signed-URL expiry refresh. Current client has a queue with SLA age, retry and
  pull-to-refresh, audited signed-image viewing with zoom, per-document
  approve/reject, and registration approve/reject actions.
- Queue pagination and filters; current first page is limited to 25.

## Administration and remaining features

- Role-aware admin home, overview counts, unified approvals inbox and member
  search/suspend/reactivate screens are not implemented.
- `role_permissions`, `has_permission`, multi-role UI, role history,
  notifications and second-admin role-change approval are not implemented.
- Share/liquidity settings, maker-checker proposals, price history and chart
  are not implemented.
- Courses, announcements, audit export and account-deletion integration into
  the unified inbox remain incomplete.
- No end-to-end KYC upload/review integration or KYC screenshot tests exist yet.
  The initial pgTAP suite passed hosted Database CI run
  48071885683; a complete policy/permission matrix is still missing.
- No deployment/migration has been applied to a Supabase project.
