# Rollback and recovery

Migrations are **forward-only**. Production changes are applied by
`db-deploy.yml`; never edit a migration that has already been deployed. The
preferred recovery for corrupted financial data is point-in-time restore (PITR)
into a new project, not ad-hoc DELETE/UPDATE on live tables.

Before every production deploy:

1. Take/confirm a database backup or PITR window.
2. Run the migration on staging with a production-like snapshot.
3. Record the current migration version (`supabase migration list`).
4. Have a named rollback owner and a freeze on writes if the migration is not
   backward compatible.

## Rules that cannot be bypassed

- `share_ledger`, `cash_ledger`, `share_snapshots` and `audit_log` have
  append-only triggers. Do not disable them to “fix” a row. Use the approved
  `reverse_ledger_entry` flow so the correction is auditable.
- `idempotency_keys`, `outbox_events`, `api_clients`, `api_rate_limits` are
  operational tables and may be pruned by an administrator with a documented
  procedure, not by clients.
- Dropping a column/table is a two-deploy operation: stop using it, deploy, then
  drop it in a later release.

## Per-migration notes

### `20261202090000_extensions_and_enums.sql`

Creates `pgcrypto`, domain enums, and `set_updated_at()`. Safe to leave in place.
Rollback would require dropping every dependent table and type; do not do it on
a live database. Restore from backup instead.

### `20261202090100_settings_and_policies.sql`

Creates `app_settings`, `valuation_policies`, and launch defaults. To undo
business changes, use the approved RPCs. A schema rollback would drop these
tables and lose valuation history; restore from backup.

### `20261202090200_members_roles_and_auth_trigger.sql`

Creates `members`, `staff_roles`, the member-number sequence and the
`auth.users` onboarding trigger. Never drop the trigger while signups are
enabled. To stop onboarding, disable signups in Auth first, then remove the
trigger in a later release.

### `20261202090300_share_core_tables.sql`

Creates the share state singleton, requests, approvals, ledgers, holdings,
snapshots, audit, outbox, idempotency and API tables. This is the financial
core. Schema rollback is restore-only. The singleton row (`share_state.id = 1`)
must never be deleted.

### `20261202090400_helper_functions.sql`

Adds money/time formatting, settings, role guards, idempotency, audit, outbox
and `apply_state_change`. Replacing these functions is safe only with the exact
previous definitions and after a full regression run; dropping them breaks
every RPC.

### `20261202090500_read_rpcs.sql`

Adds the read RPCs. A rollback that drops them breaks every client. Prefer
replacing a function body with a corrected version in a new migration.

### `20261202090600_member_write_rpcs.sql`

Adds `complete_registration` and `request_share_purchase`. Dropping
`request_share_purchase` strands pending requests; reject them first through
`reject_share_request`.

### `20261202090700_staff_share_rpcs.sql`

Adds confirmation, rejection, redemption, cash posting and pending-request
listing. Never roll back while pending approvals or pending requests exist.
Decide each pending item first.

### `20261202090800_approvals_and_admin_rpcs.sql`

Adds approvals, price/authorized-share/valuation requests, reversals and the
approval listing. If rolling back, first reject or approve every pending
`approvals` row so no maker-checker work is silently orphaned.

### `20261202090900_admin_review_and_invariants.sql`

Adds member review, queue/audit listings, staff-role management and
`check_balances()`. The reconciliation query lives in
`check_balances_internal()`; the public `check_balances()` wrapper enforces the
oversight-role check and `smoke_check()` is the service-role health probe.
`check_balances()` is read-only; keep it deployed even if other internal RPCs
are removed.

### `20261202091000_append_only_guards.sql`

Adds UPDATE/DELETE blocking triggers. Do **not** drop these triggers to make a
data correction. If a legitimate operational migration needs to touch an
append-only table, use a reviewed, separate maintenance migration with an audit
record and a restore point.

### `20261202091100_rls_and_grants.sql`

Enables RLS, creates policies, revokes direct table access from `anon` and
`authenticated`, and grants the RPC surface. A rollback that grants direct table
writes is a security incident. Restore the previous grants from source control.

### `20261202091200_storage_realtime.sql`

Creates the private `member-ids` bucket, per-member folder policies, a
secretary/admin read policy for ID review, and the `share_state` realtime
publication. Deleting the bucket deletes ID documents. Export and retain
documents per policy before any rollback; then restore the bucket and policies
from this migration.

### `20261202091300_integration_api.sql`

Adds service-role-only helpers for the integration API and outbox dispatcher.
These are not part of the member contract. Safe to drop only when the Edge
Functions are undeployed and no dispatcher is running; otherwise they fail
closed with `internal_error`.

### `20261202091400_integration_api_v1.sql`

Reverting the integration API read models requires dropping
`get_members_for_api`, `get_share_ledger_for_api` and
`get_cash_ledger_for_api` and revoking their service-role grants. The
`api-v1` Edge Function must be rolled back to the previous image in the
same deploy; leaving the new function with the old database yields 500s.
No persisted data is changed.

## Recovering from a bad migration

1. Stop the deploy workflow and revoke the deploy token.
2. If writes are affected, put the API into maintenance mode (disable the Edge
   Functions and revoke client keys).
3. Restore the last known-good backup/PITR into a **new** project.
4. Replay only the audited events after the restore point, or accept the
   documented data-loss window in writing.
5. Re-run `check_balances()`, the pgTAP suite and the regression runner against
   the restored project before switching traffic.
6. Record the incident, the restored version and the follow-up migrations.
