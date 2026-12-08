# KYC and roles end-to-end confirmation

| Journey | Steps | Expected | Result | Evidence |
| --- | --- | --- | --- | --- |
| Register with all steps | Complete personal, address, ID, liveness, consent and submit | Draft resumes; three JPEGs upload; submission is idempotent and queued | NOT TESTED | Four-step personal/address/ID/review form and ID front/back upload are wired; submission remains blocked until live liveness is implemented |
| Upload failure and resume | Drop network during each upload, reopen app and retry | Local file and progress survive; no duplicate document | NOT TESTED | In-process retries reuse the document id; failed local files do not survive app termination and per-file progress/backoff is not implemented |
| Liveness fail, retry and pass | Run fake-camera challenge sequences | One centered face; five challenges complete within 30 seconds; fail can retry | NOT TESTED | Liveness provider/camera is not implemented |
| Submit | Submit without consent, a verified phone, complete fields, or all documents | Server rejects invalid submission; replay returns same result | NOT TESTED | `supabase/tests/13_kyc_submissions.sql` added; not run |
| Reject one document | Secretary rejects one document with a reason | Submission needs changes; reason is visible to member | NOT TESTED | SQL migration added; not run |
| Resubmit one document | Member creates a new version and uploads only the rejected document | Approved documents remain approved and are not requested again | NOT TESTED | SQL migration added; not run |
| View status and document decisions | Member refreshes their submitted status | Timeline, per-document status and staff reason are visible | NOT TESTED | Own-row status query and UI are wired; no live Auth/database journey |
| Approve registration | Secretary approves all documents and registration | Member becomes verified and can open verified home | NOT TESTED | Staff queue/detail and document/registration actions are wired; journey still needs test accounts and live Auth/Storage |
| Reject registration | Secretary rejects the complete application with a reason | Member sees rejected status and reason | NOT TESTED | SQL migration added; not run |
| Staff cannot review own submission | Staff attempts to open or decide a self-owned submission | Server rejects the action | NOT TESTED | RPC guard and UI integration exist; requires test staff/member accounts |
| Plain member cannot open admin | Member opens review queue and details | Server rejects the RPC; no KYC data is returned | NOT TESTED | RPC role guard and staff queue UI exist; requires role-backed test session |
| Multi-role user sees union | User holds secretary and treasurer roles | Sections reflect the union of permitted roles | NOT TESTED | Permission matrix/UI not implemented |
| Role grant needs second approval | Admin proposes a role change; second admin approves | No role changes before independent approval | NOT TESTED | Role maker-checker not implemented |
| Price change needs second approval | Staff proposes a price/liquidity change; eligible reviewer approves | Share state changes only after second approval | NOT TESTED | Share/liquidity admin not implemented |
| Account deletion enters inbox | Member requests deletion | Request appears in the approvals inbox | NOT TESTED | Existing separate deletion queue; unified inbox not implemented |

## Progress checklist

- [ ] Registration flow tested end-to-end
- [ ] Upload retry and offline behavior tested
- [ ] Liveness challenge tested with fake camera
- [ ] KYC SQL and RLS tests passed
- [ ] Review queue and signed-URL function tested
- [ ] Role permission matrix and maker-checker tested
- [ ] Price/liquidity approval flow tested

The local environment has no `supabase` CLI, `psql`, or `deno`; the KYC SQL
and Edge Function have not been executed here. No row above is marked PASS.
