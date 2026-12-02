# Rollback Plan

Migrations are forward-only. Rollback is performed by creating a new forward migration that reverses the effect safely. Never edit an applied migration.

## General procedure
1. Stop writes if the issue affects financial integrity.
2. Take/confirm backup and PITR point.
3. Assess whether rollback is schema-only or data-affecting.
4. Apply a new corrective forward migration.
5. Run `check_balances()` and regression smoke tests.
6. Re-enable writes after verification.

## Per-migration notes
| Migration | Risk | Rollback strategy |
|---|---|---|
| `0001_extensions_enums.sql` | Low | New migration to drop unused enum/type only if no dependent objects exist; otherwise deprecate. |
| `0002_members_roles_auth.sql` | Medium | New migration to adjust constraints/policies; do not drop member data. Preserve audit trail. |
| `0003_share_state_ledgers.sql` | High | No destructive rollback. Corrective migration adding constraints/functions; ledger data is append-only and never deleted. |
| `0004_rpcs_core.sql` | High | Deploy previous RPC definitions as a new forward migration after compatibility review. |
| `0005_approvals_audit_outbox.sql` | Medium | Disable affected workflow by policy/flag in new migration; keep audit/outbox rows. |
| `0006_storage_rls_hardening.sql` | Medium | New migration adjusting policies; verify with RLS matrix before deploy. |
| `0007_api_clients_integration.sql` | Low/Medium | Revoke affected API client scopes or deactivate client rows; corrective migration for function/view changes. |

## Data incident rules
- Ledger rows are never updated/deleted; corrections are reverse entries.
- If balances diverge, freeze write RPCs, restore from PITR to staging for analysis, then patch forward in production.
- Any manual fix requires an audit_log entry and postmortem in docs.
