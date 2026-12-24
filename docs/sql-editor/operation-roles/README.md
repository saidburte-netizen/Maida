# Supabase SQL Editor deployment parts

These ordered parts contain the seven new migrations (`20261223090000`–`20261223090600`) split at complete statement boundaries (never inside a function body) to fit the SQL Editor. Run `partNN.sql` in numeric order. Parts after `part01` are self-contained transactions; the enum additions in `part01` are autocommitted as required by PostgreSQL.

| Part | Bytes | Source migration |
| --- | ---: | --- |
| [part01.sql](part01.sql) | 834 | `20261223090000_add_operation_roles.sql` |
| [part02.sql](part02.sql) | 2323 | `20261223090100_active_staff_and_admin_rpcs.sql` |
| [part03.sql](part03.sql) | 2981 | `20261223090100_active_staff_and_admin_rpcs.sql` |
| [part04.sql](part04.sql) | 2360 | `20261223090100_active_staff_and_admin_rpcs.sql` |
| [part05.sql](part05.sql) | 3938 | `20261223090100_active_staff_and_admin_rpcs.sql` |
| [part06.sql](part06.sql) | 4801 | `20261223090100_active_staff_and_admin_rpcs.sql` |
| [part07.sql](part07.sql) | 4026 | `20261223090100_active_staff_and_admin_rpcs.sql` |
| [part08.sql](part08.sql) | 3318 | `20261223090200_staff_tasks.sql` |
| [part09.sql](part09.sql) | 3292 | `20261223090200_staff_tasks.sql` |
| [part10.sql](part10.sql) | 2794 | `20261223090200_staff_tasks.sql` |
| [part11.sql](part11.sql) | 3870 | `20261223090200_staff_tasks.sql` |
| [part12.sql](part12.sql) | 2571 | `20261223090200_staff_tasks.sql` |
| [part13.sql](part13.sql) | 3022 | `20261223090300_role_permission_matrix.sql` |
| [part14.sql](part14.sql) | 3688 | `20261223090300_role_permission_matrix.sql` |
| [part15.sql](part15.sql) | 4440 | `20261223090300_role_permission_matrix.sql` |
| [part16.sql](part16.sql) | 3568 | `20261223090300_role_permission_matrix.sql` |
| [part17.sql](part17.sql) | 3647 | `20261223090300_role_permission_matrix.sql` |
| [part18.sql](part18.sql) | 7242 | `20261223090300_role_permission_matrix.sql` |
| [part19.sql](part19.sql) | 4083 | `20261223090300_role_permission_matrix.sql` |
| [part20.sql](part20.sql) | 599 | `20261223090300_role_permission_matrix.sql` |
| [part21.sql](part21.sql) | 2904 | `20261223090400_demo_seed_helpers.sql` |
| [part22.sql](part22.sql) | 8836 | `20261223090400_demo_seed_helpers.sql` |
| [part23.sql](part23.sql) | 3395 | `20261223090400_demo_seed_helpers.sql` |
| [part24.sql](part24.sql) | 6271 | `20261223090400_demo_seed_helpers.sql` |
| [part25.sql](part25.sql) | 981 | `20261223090400_demo_seed_helpers.sql` |
| [part26.sql](part26.sql) | 3004 | `20261223090500_resubmission_version_tracking.sql` |
| [part27.sql](part27.sql) | 821 | `20261223090600_service_role_table_grants.sql` |

Review `docs/ROLLBACK.md` before applying. Never paste production credentials into SQL files.
