# Maida SACCO Shared Contract v1

This document is the source of truth for the app/backend boundary. Names must match exactly. Changes inside v1 must be additive; breaking changes require v2.

## Types
- Money JSON fields: string with 2 decimals, e.g. `"1234.50"`. Never float.
- Share counts: integers.
- Times: ISO-8601 UTC timestamptz, e.g. `"2026-12-26T09:00:00Z"`.
- IDs: UUID unless noted.

## Enums
- `app_role`: `member`, `secretary`, `treasurer`, `board_chair`, `control_committee`, `admin`
- `member_status`: `draft`, `pending_review`, `verified`, `rejected`, `suspended`
- `request_status`: `pending`, `confirmed`, `rejected`, `cancelled`, `expired`
- `cash_direction`: `in`, `out`
- `cash_category`: `share_purchase`, `share_redemption`, `deposit`, `withdrawal`, `expense`, `income`, `adjustment`

## RPC: `get_share_state()`
Returns:
```json
{
  "version": 12,
  "as_of": "2026-12-26T09:00:00Z",
  "currency": "ETB",
  "authorized_shares": 100000,
  "sold_shares": 675,
  "remaining_shares": 99325,
  "offer_price": "100.00",
  "sold_value": "67500.00",
  "remaining_value": "9932500.00",
  "pooled_cash": "67500.00",
  "current_share_value": "100.00",
  "policy": {"code": "nav_v1", "version": 1}
}
```

## Formulas (policy `nav_v1`)
- `remaining_shares = authorized_shares - sold_shares`
- `sold_value = sum of share ledger amounts (issues minus redemptions)`
- `remaining_value = remaining_shares * offer_price`
- `pooled_cash = sum of signed cash ledger amounts`
- `current_share_value = (pooled_cash + net_other_assets) / sold_shares`, rounded half-up to 2 decimals; equals `offer_price` when `sold_shares = 0`.
- `net_other_assets` defaults to 0 and changes only through approved valuation adjustments.

## RPCs
### Read
- `get_share_state()`
- `get_share_history(p_limit int, p_before_version bigint)`
- `get_my_profile()`
- `get_my_holdings()`
- `list_my_requests()`
- `list_my_transactions(p_limit, p_before_id)`

### Member write
- `complete_registration(p_full_name, p_email, p_town, p_occupation, p_referrer_member_no, p_id_photo_path)`
- `request_share_purchase(p_shares int, p_idempotency_key uuid)`

### Staff
- `list_pending_requests()`
- `confirm_share_purchase(p_request_id, p_cash_received, p_payment_ref, p_idempotency_key)`
- `reject_share_request(p_request_id, p_reason)`
- `redeem_shares(p_member_id, p_shares, p_idempotency_key)`
- `post_cash_entry(p_category, p_direction, p_amount, p_memo, p_idempotency_key)`
- `list_approvals()`
- `approve_pending(p_approval_id)`
- `reject_pending(p_approval_id, p_reason)`
- `set_offer_price(p_new_price, p_reason)`
- `increase_authorized_shares(p_additional, p_reason)`
- `review_member(p_member_id, p_decision, p_note)`
- `list_member_queue()`
- `check_balances()`
- `list_audit_log(p_limit, p_before_id)`

## Error codes
Postgres exception messages start with one code:
- `insufficient_remaining_shares`
- `insufficient_cash`
- `version_conflict`
- `forbidden`
- `validation_failed`
- `approval_required`
- `not_verified`

Replaying the same idempotency key returns the original result, not an error.

## Auth
- Supabase Auth phone OTP: `signInWithOtp`, `verifyOTP` type `sms`.
- Email OTP fallback behind feature flag `EMAIL_OTP_FALLBACK`.
- Dev uses Supabase test phone numbers; never hard-code OTPs.

## Integration prep
- Stable UUID ids plus `member_no`.
- Nullable `external_id` on members/share_ledger/cash_ledger.
- Edge API v1 and outbox events are additive and versioned.
