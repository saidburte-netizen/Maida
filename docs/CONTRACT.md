# Maida SACCO — SHARED CONTRACT v1

This document is the agreement between the Supabase backend and every client
(the mobile app, admin tools, and integrations). If an RPC name, parameter,
JSON field, or error prefix changes, this document and
`supabase/tests/09_contract_shapes.sql` must change in the same pull request.

The database is the source of truth. Clients must call the RPCs below and must
not write tables directly; RLS deliberately grants no INSERT/UPDATE/DELETE to
`anon` or `authenticated`.

## 1. Value conventions

| Kind | Representation | Example |
| --- | --- | --- |
| Money | JSON string, exactly two decimals, no thousands separators | `"1250.00"`, `"-30.50"` |
| Shares | JSON integer (PostgreSQL `bigint`) | `42` |
| Timestamps | ISO-8601 UTC with milliseconds and `Z` | `"2026-12-02T09:15:04.123Z"` |
| UUIDs | lowercase canonical UUID string | `"a0000000-0000-4000-8000-000000000001"` |
| Percentages/NAV | Money string | `"102.35"` |

Money is only formatted at the JSON boundary by `public.format_money`. Database
columns are `numeric(18,2)`. Clients must parse money as decimal, never as a
binary float, and must send money as a decimal string or number with at most two
decimals.

## 2. Authentication and roles

The client authenticates with Supabase Auth using passwords only. Public
sign-up creates an already-confirmed email/password account (with optional
phone/password support for an existing phone identity), and the app then signs
in with password. Staff accounts are created confirmed by an admin and can sign
in with email/password or phone/password where present. Password reset uses
email or phone recovery links/codes without an in-app OTP step; a signed-in
user changes their password only after re-entering the current password.
There are no verification-code, captcha or security-question requirements.
Passwords are at least 8 characters. With PostgREST this means a JWT whose
`sub` is the member's `auth.users.id`.

| Role | How it is obtained | Capabilities |
| --- | --- | --- |
| `anon` | no JWT | no RPCs and no table access |
| authenticated member | email/password or phone/password | own profile, holdings, requests, transactions; purchase requests |
| verified member | ID review complete | `get_share_state`, `get_share_history` in addition to member capabilities |
| `secretary` | `staff_roles` | member review, purchase confirm/reject, pending list |
| `treasurer` | `staff_roles` | purchase confirm/reject, cash entries, redemption requests |
| `board_chair` | `staff_roles` | approvals, price/authorized-share/valuation requests, reversals |
| `control_committee` | `staff_roles` | **read-only** audit/approval views; blocked from writes |
| `admin` | `staff_roles` | staff/member account management, all approval/staff operations, share-price and registration review, courses |
| `registration_reviewer` | `staff_roles` | registration review queue, signed document viewing, per-document approve/reject reasons, whole-registration decisions |
| `support` | `staff_roles` | assigned task queues and status updates only; cannot call reviewer/treasury/finance/admin RPCs |
| `cashier` | `staff_roles` | pending purchase desk confirm/reject only; cannot post cash entries or redeem shares |
| `loan_officer` | `staff_roles` | assigned loan task queues and status updates only |
| `accountant` | `staff_roles` | balance checks, cash ledger and profit-distribution views; no cash posting or staff administration |
| `finance_manager` | `staff_roles` | accounting views and permitted finance approvals; no staff administration or direct cash posting |

`control_committee` is intentionally read-only. `require_verified()` rejects it
even for member actions such as purchasing shares. Aggregate reads
(`get_share_state`, `get_share_history`) require a verified member or any active
staff role; anonymous clients are rejected. `check_balances()` is limited to
`control_committee`, `treasurer`, `board_chair`, `accountant`,
`finance_manager` and `admin`. Disabled staff retain role rows for display but
all role helpers require an active staff profile, and the database rejects
cross-role RPC calls even if the client UI hides the action.

## 3. Error contract

RPCs raise PostgreSQL exceptions with this shape:

```
<code>: <human readable detail>
```

The code before the first `:` is stable. Clients must branch on the code, not on
the detail text.

| Code | Typical HTTP (PostgREST) | Meaning |
| --- | --- | --- |
| `validation_failed` | 400 | bad input, wrong state, duplicate business key |
| `forbidden` | 403 | missing role, self-approval, read-only role |
| `not_verified` | 403 | member has not passed ID review |
| `insufficient_cash` | 409 | operation would make pooled cash negative |
| `insufficient_remaining_shares` | 409 | purchase exceeds authorized minus sold |

Every other SQLSTATE is a bug or infrastructure failure and must not be mapped
to a user-facing business message.

## 4. Idempotency

Write RPCs that move money or create requests take `p_idempotency_key uuid`.

- A key is globally unique in `public.idempotency_keys`.
- Replaying the same operation with the same key returns the stored JSON
  response byte-for-byte and must not create ledger rows again.
- Reusing a key for a different operation raises
  `validation_failed: idempotency key belongs to another operation`.
- Clients generate a fresh UUIDv4 per logical action and retry with that same
  UUID on network failure.

The key is also written to the append-only ledger rows it creates, so duplicate
delivery is rejected by a unique constraint as a second line of defence.

## 5. Maker-checker approvals

Sensitive actions create a row in `public.approvals` and return
`status: "pending"`. A different staff user must approve it.

- A user can never approve their own request (`forbidden`).
- Only `board_chair` and `admin` can approve or reject approvals.
- One `offer_price` and one `authorized_shares` approval may be pending at a
  time; retrying the same value returns the existing approval.
- Approvals: `share_redemption`, `cash_outflow`, `offer_price`,
  `authorized_shares`, `valuation_adjustment`, `ledger_reversal`.
- Redemptions always require approval. Cash outflows above
  `approval_threshold_etb` (default `10000.00`) require approval; smaller
  outflows post immediately.
- Ledger corrections are **new reverse entries**, never edits or deletes.

## 6. Read RPCs

### `get_share_state() returns jsonb` — `anon`, authenticated

```json
{
  "version": 17,
  "as_of": "2026-12-02T09:15:04.123Z",
  "currency": "ETB",
  "authorized_shares": 100000,
  "sold_shares": 1250,
  "remaining_shares": 98750,
  "offer_price": "100.00",
  "sold_value": "125000.00",
  "remaining_value": "9875000.00",
  "pooled_cash": "130000.00",
  "current_share_value": "104.00",
  "policy": { "code": "nav_v1", "version": 1 }
}
```

### `get_share_history(p_limit integer default 50, p_before_version bigint default null)`

Returns `{ "items": [ ...snapshot objects... ] }`, newest first. `p_limit` is
clamped to 1..200. Each item has the same money fields as `get_share_state` plus
`net_other_assets`, `sold_value`, `remaining_value`, and `policy`.

### `get_my_profile() returns jsonb` — authenticated

`id`, `member_no`, `full_name`, `phone`, `email`, `town`, `occupation`,
`referrer_member_no`, `id_photo_path`, `status`, `external_id`, `created_at`,
`updated_at`, `roles` (array of role strings).

### `get_my_holdings() returns jsonb` — authenticated

```json
{
  "member_id": "…",
  "member_no": "MD-000042",
  "shares": 120,
  "current_share_value": "104.00",
  "value": "12480.00",
  "as_of": "2026-12-02T09:15:04.123Z",
  "version": 17
}
```

### `list_my_requests() returns jsonb` — authenticated

`{ "items": [ { "id", "kind", "shares", "status", "price_per_share", "amount",
"cash_received", "payment_ref", "rejection_reason", "approval_id",
"share_ledger_id", "cash_ledger_id", "created_at", "reviewed_at" } ] }`,
newest first. Nullable fields are `null`, never omitted.

### `list_my_transactions(p_limit integer default 50, p_before_id bigint default null)`

`{ "items": [ { "type": "share"|"cash", "share_ledger_id", "cash_ledger_id",
"share_kind", "direction", "category", "shares", "price_per_share", "amount",
"cash_amount", "memo", "payment_ref", "request_id", "created_at" } ] }`.

## 7. Member write RPCs

### `complete_registration(p_full_name, p_email, p_town, p_occupation, p_referrer_member_no, p_id_photo_path)`

All parameters are `text`. `p_full_name` is required; `p_email` is required and
must be a valid email (the app blocks empty email before calling); nullable
fields `p_town`, `p_occupation`, `p_referrer_member_no`, and `p_id_photo_path`
may be `null`. Requires authentication. The member moves to `pending_review`;
ID review is separate. Returns the profile object from `get_my_profile()`.

### `request_share_purchase(p_shares bigint, p_idempotency_key uuid)`

Requires a verified member. `p_shares` must be positive and no more than
`authorized_shares - sold_shares`. The request records the offer price at
request time. Returns:

```json
{
  "request_id": "…",
  "status": "pending",
  "kind": "purchase",
  "shares": 10,
  "price_per_share": "100.00",
  "amount": "1000.00",
  "created_at": "2026-12-02T09:15:04.123Z"
}
```

## 8. Staff RPCs

### `list_pending_requests()`

Secretary/treasurer/chair/control/admin. Returns `{ "items": [ { "request_id",
"kind", "member_id", "member_no", "full_name", "phone", "shares",
"price_per_share", "amount", "status", "created_at" } ] }`, oldest first.

### `confirm_share_purchase(p_request_id uuid, p_cash_received numeric, p_payment_ref text, p_idempotency_key uuid)`

Secretary/treasurer/admin. **`p_cash_received` must equal
`shares × current offer price` exactly**; partial payments and overpayments are
rejected with `validation_failed`. Creates the `issue` share ledger row, the
`share_purchase` cash inflow, updates holdings and state, emits outbox events.
Returns `request_id`, `status: "confirmed"`, `share_ledger_id`,
`cash_ledger_id`, `shares`, `price_per_share`, `amount`, `version`,
`confirmed_at`.

> Ambiguity resolved for v1: confirmation uses the **current** offer price, not
> the price stored when the request was made. The app should re-read
> `get_share_state` before collecting cash. A future contract may lock the
> request price instead; see §12.

### `reject_share_request(p_request_id uuid, p_reason text)`

Secretary/treasurer/admin. `p_reason` required. Idempotent for an already
rejected request. Returns `request_id`, `status: "rejected"`, `reason`,
`rejected_at`.

### `redeem_shares(p_member_id uuid, p_shares bigint, p_idempotency_key uuid)`

Treasurer/chair/admin. Creates a pending `share_redemption` approval. Value is
estimated at the current NAV but **settled at the NAV when the approval is
executed**. Returns `approval_id`, `request_id`, `status`, `kind`, `member_id`,
`member_no`, `shares`, `estimated_amount`, `created_at`.

### `post_cash_entry(p_category cash_category, p_direction cash_direction, p_amount numeric, p_memo text, p_idempotency_key uuid)`

Treasurer/admin. Categories: `deposit`, `withdrawal`, `expense`, `income`,
`adjustment`. `share_purchase`/`share_redemption` are reserved for share RPCs.
`in` is only valid for `deposit`, `income`, `adjustment`; `out` only for
`withdrawal`, `expense`, `adjustment`. Outflows above threshold return
`status: "pending_approval"` with `approval_id`, `threshold`; otherwise
`status: "posted"` with `cash_ledger_id`, `version`, `posted_at`.

### `set_offer_price(p_new_price numeric, p_reason text)`

Chair/admin. Creates a pending `offer_price` approval. Returns `approval_id`,
`status`, `kind`, `new_price`, `created_at`. The offer price changes only when
approved.

### `increase_authorized_shares(p_additional bigint, p_reason text)`

Chair/admin. Returns `approval_id`, `status`, `kind`, `additional_shares`,
`created_at`.

### `post_valuation_adjustment(p_delta numeric, p_reason text)`

Chair/admin. Adjusts `net_other_assets` after approval. Returns `approval_id`,
`status`, `kind`, `delta`, `created_at`. **Internal/admin RPC, not in the app’s
minimum surface.**

### `reverse_ledger_entry(p_ledger_kind text, p_ledger_id bigint, p_reason text)`

Treasurer/chair/admin. `p_ledger_kind` is `share` or `cash`. Creates a pending
`ledger_reversal` approval. A row can be reversed once, and a reversal cannot be
reversed. Returns `approval_id`, `status`, `kind`, `ledger_kind`, `ledger_id`,
`created_at`.

### `list_approvals()`

Staff. Returns `{ "items": [ { "approval_id", "kind", "status", "requested_by",
"approved_by", "request_id", "payload", "reason", "threshold_reason",
"created_at", "decided_at" } ] }`, newest first.

### `approve_pending(p_approval_id uuid)`

Chair/admin, never the requester. Applies the pending effect atomically.
Returns `approval_id`, `status: "approved"`, `kind`, `applied` (kind-specific
object), `version`, `decided_at`.

### `reject_pending(p_approval_id uuid, p_reason text)`

Chair/admin, never the requester. Returns `approval_id`, `status: "rejected"`,
`kind`, `reason`, `decided_at`.

### `review_member(p_member_id uuid, p_decision text, p_note text)`

Secretary/admin. `p_decision` is `approve` or `reject`. Approving moves the
member to `verified`; rejecting records the note and the ID document becomes
eligible for retention cleanup. Returns the member summary and decision.

### `list_member_queue()`, `list_audit_log(p_limit, p_before_id)`, `grant_staff_role(p_user_id, p_role)`, `revoke_staff_role(p_user_id, p_role)`

Staff/admin operational RPCs. `grant_staff_role`/`revoke_staff_role` are
admin-only and are **internal/admin RPCs, not part of the app’s minimum
surface**. `check_balances()` returns a table of `(check_code, expected,
actual)` rows and must be empty in a healthy database; it is limited to
`control_committee`, `treasurer`, `board_chair` and `admin`. `smoke_check()` is
a service-role-only probe returning `{healthy, failures}`.

## 9. Tables and RLS

RLS is enabled on every table in `public`. Members can read their own profile,
holdings, requests and transactions. Staff read according to role. Ledgers
(`share_ledger`, `cash_ledger`), snapshots, audit log and outbox are
append-only; UPDATE/DELETE is blocked by triggers even for the table owner.
`outbox_events`, `api_clients`, `api_rate_limits` and `idempotency_keys` have no
member policies and are reachable only by `service_role`.

The private Storage bucket `member-ids` stores ID documents under
`<member_uuid>/...`; members may only read/write their own folder, staff review
uses signed URLs.

## 10. Integration API (Edge Function `api-v1`)

Read-only, server-to-server, authenticated with `X-API-Key: <key>`. See
[`openapi.yaml`](./openapi.yaml). The database stores only a SHA-256 digest in
`api_clients.hashed_key`; clients are created with
`scripts/sql/create-api-client.sql` (or an equivalent admin procedure).
Successful authentication updates `api_clients.last_used_at`.

Endpoints and required scopes:

| Endpoint | Scope | Cursor |
| --- | --- | --- |
| `GET /health` | none | — |
| `GET /v1/share-state` | `read:share_state` | — |
| `GET /v1/members?updated_since=` | `read:members` | `after_id` (member UUID) |
| `GET /v1/ledger/shares?after_id=` | `read:ledger` | numeric ledger id |
| `GET /v1/ledger/cash?after_id=` | `read:ledger` | numeric ledger id |

Rate limit is per API key per UTC minute. Every JSON response carries a strong
`ETag` and `Cache-Control: private, max-age=15` for share state or
`private, max-age=30` for sync endpoints; clients should send `If-None-Match`
and accept `304 Not Modified`. Sync endpoints return `{ items, next_after_id }`;
passing `next_after_id` back as `after_id` continues the scan. The API returns
the same money/timestamp conventions as the RPCs.

## 11. Outbox

Every state change writes `outbox_events` and a snapshot. The
`outbox-dispatcher` Edge Function claims due events with `SKIP LOCKED`, POSTs
them to `OUTBOX_WEBHOOK_URL`, and retries with exponential backoff
(30 s → 1 h cap). Receivers verify
`x-maida-signature: sha256=HMAC_SHA256(secret, timestamp + "." + raw_body)`.

## Phase B/C/E app additions (draft; requires owner sign-off)

- `update_my_profile(p_full_name text, p_town text default null, p_occupation text default null, p_email text default null)`
  returns `get_my_profile()` JSON for the authenticated member; `p_email`, when
  provided, must be valid and is kept in sync with Auth. SECURITY DEFINER;
  RLS still applies to `members`.
- `record_pool_disbursement(p_pool_code text, p_amount numeric, p_memo text, p_idempotency_key uuid)`
  returns jsonb. Requires treasurer/admin. Validates pool exists, amount is
  positive, memo is present, idempotency key is present. Creates a
  `cash_outflow` approval whose payload records `pool_code`, `amount`, `memo`,
  and `idempotency_key`. The caller cannot approve their own request. Approval
  by `board_chair`/`admin` fires a cash-ledger trigger that appends pool
  `disbursement` `pool_ledger` and `pool_disbursement` `cash_ledger` rows
  atomically, checks pooled cash and minimum reserve, updates
  `share_state.pooled_cash`, and records idempotent replay.
  `check_pool_balances()` is added and included in `smoke_check()`; staff can
  call `check_pool_balances()`, other callers receive `forbidden`.
  `apply_pool_disbursement_to_ledger()` is trigger-only and not executable by
  `anon` or `authenticated`.
- `list_all_courses()` returns all courses (published + unpublished + archived)
  for `secretary`/`admin` course management. Its boolean `published`/`archived`
  fields are derived from `courses.status`. `list_courses()` remains
  member-facing published courses only.
- Edge Function `kyc-signed-url` (`POST`): `secretary`/`admin` only; accepts a
  `document_id` UUID; returns a 300-second `{ signed_url, expires_in }`; never
  exposes raw stored paths to members. Direct staff SELECT on the
  `kyc-documents` storage bucket is removed; review uses this signed-URL path.
- Edge Function `admin-create-staff` (`POST`): `admin`-only; accepts
  `display_name`, `phone`, `password`, `role`, optional `title`; creates auth
  user + `staff_roles` + `staff_profiles`, marks the member verified with
  rollback on failure; returns `{ user_id, role, phone, display_name }`; does
  not return secrets.
- New app screens/routes are wired; loading/empty/error/offline states and
  en/am/om strings are required. Amharic/Oromo strings in this branch are
  machine-assisted and require human review (`docs/L10N_REVIEW.md`).

## Annual results and audited valuation (additive)

- `record_annual_results(p_fiscal_year integer, p_audited_net_profit numeric, p_total_assets numeric, p_total_liabilities numeric, p_member_savings numeric, p_total_shares_at_year_end bigint, p_audit_report_ref text, p_idempotency_key uuid)`
  is treasurer/admin-only. It stores a draft, snapshots the configured
  Ethiopian fiscal-year-end label and the sold shares at recording time, and
  creates a pending `annual_results` approval. Member savings are a liability
  and must be included in total liabilities.
- `approve_annual_results(p_annual_results_id uuid)` is board-chair/control-
  committee only, rejects self-approval, and posts the audited valuation in the
  same transaction. When VPS is positive it sets `current_share_value` to VPS
  through the existing state-change/snapshot/audit/outbox path. It never changes
  `offer_price`; that remains controlled by `set_offer_price`. When VPS is null,
  zero, or negative, the result is still approved, the price is left unchanged,
  and distinct board-chair/admin notifications plus `valuation.skipped`
  audit/outbox events are written.
- `list_annual_results()` returns the staff list, including status, approval
  state, share basis, snapshots and formatted amounts.
- `get_valuation_metrics()` is verified-member-only and returns the latest
  approved row's EPS, VPS, net assets, fiscal year, Ethiopian year-end label,
  share basis and audit timestamp. EPS is audited net profit divided by shares;
  VPS is net assets divided by shares; shares are zero-safe (null metrics).
- `app_settings.valuation_share_basis` is `'authorized'` or `'sold'` (default
  `'authorized'`). `app_settings.fiscal_year_end_ethiopian` defaults to
  `'Sene 30'`. Both are read at runtime, so the owner can change them without a
  migration.
- App routes: `/admin/annual-results` (record and approve) and the member
  “Audited share value” card on the dashboard. Both use loading, empty, error
  and offline states.

## 12. Ambiguities and decisions still needed

These are recorded so they are not silently changed:

1. **SMS provider and sender ID** — Supabase needs an SMS provider or a
   `send_sms` Auth Hook. Ethiopian provider, shortcode, and per-message cost are
   not chosen. See [`SMS_PROVIDER.md`](./SMS_PROVIDER.md).
2. **Initial authorized shares** — launch default is `100000`. Finance/board
   must confirm the real authorized share capital before production.
3. **Cash approval threshold** — default `10000.00 ETB`. Board must confirm.
4. **Valuation formula (`nav_v1`)** — `(pooled_cash + net_other_assets) /
   sold_shares`, or `offer_price` while no shares are sold, rounded half-up to
   two decimals. Requires sign-off from the board/auditor.
5. **Confirmation price** — v1 uses the current offer price at confirmation,
   while the request snapshots the price at request time. Choose whether to lock
   the request price for a grace period.
6. **Overpayment** — v1 requires cash received to equal the amount due exactly.
   Decide whether to accept overpayment and record a credit.
7. **Redemption settlement price** — v1 settles at approval-time NAV. Decide
   whether a request should quote a firm price and expiry.
8. **Partial fills** — not supported in v1.
9. **API write surface** — the integration API is read-only in v1. If partners
   must submit purchases, add a scoped write endpoint that maps to a verified
   member identity rather than letting a service key impersonate members.
