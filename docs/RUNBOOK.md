# Maida SACCO operations runbook

This runbook covers first deployment, the first administrator, routine
maker-checker operations, and recovery. It assumes the migrations in
`supabase/migrations/` have been reviewed and are applied through CI or
`supabase db push`.

## 1. Before the first deploy

1. Confirm the production project's PostgreSQL major version with
   `show server_version;` and set `db.major_version` in `supabase/config.toml`
   to match it.
2. Confirm PITR or scheduled backups are enabled in the Supabase dashboard.
3. Set the Edge Function secrets:
   - `API_KEY_PEPPER` (or the configured API key hashing secret)
   - `OUTBOX_WEBHOOK_URL`
   - `OUTBOX_WEBHOOK_SECRET`
   - `OUTBOX_DISPATCHER_SECRET`
4. Confirm Supabase Auth has password signup enabled and email/SMS OTP
   confirmations disabled (the app creates confirmed password accounts through
   `public-signup` and `admin-create-staff`).
5. Deploy with `supabase db push`, then deploy the functions with
   `supabase functions deploy`; `public-signup`, `api-v1` and
   `outbox-dispatcher` use `--no-verify-jwt`.

Migrations are forward-only after the first successful push. Never edit an
applied migration; add a new one.

## 2. Bootstrap the first administrator

There is deliberately no public "make me admin" RPC. The first administrator is
created by an operator with database access.

1. Create the person's confirmed Supabase Auth user through the dashboard
   (email/password or phone/password, no OTP), or let them create a password
   account through the app. The auth trigger creates a `public.members` row
   in `draft` status with a generated member number.
2. Find the user id:

   ```sql
   select id, phone, email, created_at
   from auth.users
   where email = '<email>' or phone = '<E.164 phone without +>';
   ```

3. Grant the first admin role as the database owner (service role or SQL
   editor):

   ```sql
   insert into public.staff_roles (user_id, role, granted_by)
   values ('<auth-user-uuid>', 'admin', null)
   on conflict (user_id, role) do nothing;
   ```

   `granted_by` is nullable specifically for bootstrap. Every later staff
   account and role change must go through the admin Staff screen/Edge Function
   (`admin-create-staff`), which writes audit rows and keeps Auth plus profile
   active state in sync.
4. Verify:

   ```sql
   select user_id, role, granted_at
   from public.staff_roles
   where role = 'admin';
   ```

5. Sign in as that user and call `public.get_my_profile()`; `roles` must
   include `admin`. Use `public.grant_staff_role(...)` for all further roles.

Keep the bootstrap SQL out of application code and never expose the service
role key to the mobile app.

## 3. First production initial state

Migrations install the singleton state, `nav_v1` policy, snapshot version 1,
and the private `member-ids` bucket. Verify after deploy:

```sql
select id, version, authorized_shares, offer_price, policy_code
from public.share_state;

select count(*) from public.check_balances_internal();
select public.smoke_check();
```

`check_balances_internal()` must return no rows and `smoke_check()` must return
`{"healthy": true, ...}`. Only the service role may call `smoke_check()`.

## 4. Routine operations

### Purchase requests

The member calls `request_share_purchase(shares, idempotency_key)`. Secretary
or treasurer calls `confirm_share_purchase(...)` with the exact cash received;
an underpayment returns `insufficient_cash`, overpayment returns
`validation_failed`. Rejection is `reject_share_request(...)`.

### Redemptions, price, authorized shares, valuation, reversals

These are maker-checker actions. The requester creates a pending approval and a
different board chair or admin approves it with `approve_pending(...)`. A user
can never approve their own request. `reject_pending(...)` records the reason.

### Cash outflows

Outflows at or below `app_settings.approval_threshold_etb` post directly for a
treasurer. Larger outflows create a pending approval. Change the threshold only
with a reviewed, audited update; the default is `10000.00` ETB.

```sql
select key, value from public.app_settings
where key = 'approval_threshold_etb';
```

### Idempotency and retries

Clients must reuse the same idempotency key when retrying the same operation.
Reusing a key for a different operation or member is rejected. Do not delete
`idempotency_keys` rows to "fix" a retry.

## 5. Monitoring and reconciliation

- `db-ci` must be green on `main` before any deploy.
- Watch Edge Function errors for `api-v1` and `outbox-dispatcher`.
- Schedule `public.smoke_check()` and alert on `healthy = false`.
- Schedule a role-restricted `public.check_balances()` call; any row is an
  incident. Use `check_balances_internal()` only from break-glass SQL access.
- Check `outbox_events` for growing undelivered rows and webhook failures.

## 6. Incident and rollback

Application rollback is a redeploy of the previous function/app image. Database
changes are forward-only: apply a reviewed corrective migration. Do not edit
`share_ledger`, `cash_ledger`, `audit_log` or `share_snapshots` directly; use an
approved reversal RPC so the audit trail remains append-only.

For a full restore, follow `docs/ROLLBACK.md`. After any restore:

1. Run `select public.smoke_check();`.
2. Run `public.check_balances()` as an oversight role.
3. Confirm the `member-ids` bucket and its policies exist and are private.
4. Re-run the Edge Function health checks.
