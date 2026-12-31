# Supabase SQL Editor deployment parts — share trading

These ordered parts contain the share-trading migrations (`20261227100000`–`20261227100500` and `20261231100000`) split at complete statement boundaries (never inside a function body) to fit the SQL Editor. Run `partNN.sql` in numeric order. Parts after `part01` are self-contained transactions; the enum additions in `part01` are autocommitted as required by PostgreSQL. Parts containing a single function body larger than 4 KB cannot be split further.

Apply them in order after the current hosted schema (through `20261223090600`) and before deploying the new app build. All statements are safe to re-run.

| Part | Bytes | Source migration |
| --- | ---: | --- |
| [part01.sql](part01.sql) | 656 | `20261227100000_share_trade_statuses.sql` |
| [part02.sql](part02.sql) | 3922 | `20261227100100_share_trade_schema.sql` |
| [part03.sql](part03.sql) | 3561 | `20261227100100_share_trade_schema.sql` |
| [part04.sql](part04.sql) | 3667 | `20261227100100_share_trade_schema.sql` |
| [part05.sql](part05.sql) | 2518 | `20261227100100_share_trade_schema.sql` |
| [part06.sql](part06.sql) | 3517 | `20261227100200_share_market_chart_and_about.sql` |
| [part07.sql](part07.sql) | 2913 | `20261227100200_share_market_chart_and_about.sql` |
| [part08.sql](part08.sql) | 5811 | `20261227100200_share_market_chart_and_about.sql` |
| [part09.sql](part09.sql) | 4002 | `20261227100200_share_market_chart_and_about.sql` |
| [part10.sql](part10.sql) | 2634 | `20261227100200_share_market_chart_and_about.sql` |
| [part11.sql](part11.sql) | 1107 | `20261227100300_admin_trade_settings.sql` |
| [part12.sql](part12.sql) | 5666 | `20261227100300_admin_trade_settings.sql` |
| [part13.sql](part13.sql) | 518 | `20261227100300_admin_trade_settings.sql` |
| [part14.sql](part14.sql) | 3947 | `20261227100400_share_trade_rpcs.sql` |
| [part15.sql](part15.sql) | 4403 | `20261227100400_share_trade_rpcs.sql` |
| [part16.sql](part16.sql) | 4002 | `20261227100400_share_trade_rpcs.sql` |
| [part17.sql](part17.sql) | 2762 | `20261227100400_share_trade_rpcs.sql` |
| [part18.sql](part18.sql) | 5425 | `20261227100400_share_trade_rpcs.sql` |
| [part19.sql](part19.sql) | 2624 | `20261227100400_share_trade_rpcs.sql` |
| [part20.sql](part20.sql) | 3300 | `20261227100400_share_trade_rpcs.sql` |
| [part21.sql](part21.sql) | 3396 | `20261227100400_share_trade_rpcs.sql` |
| [part22.sql](part22.sql) | 2822 | `20261227100400_share_trade_rpcs.sql` |
| [part23.sql](part23.sql) | 3343 | `20261227100400_share_trade_rpcs.sql` |
| [part24.sql](part24.sql) | 2856 | `20261227100400_share_trade_rpcs.sql` |
| [part25.sql](part25.sql) | 3313 | `20261227100400_share_trade_rpcs.sql` |
| [part26.sql](part26.sql) | 12868 | `20261227100400_share_trade_rpcs.sql` |
| [part27.sql](part27.sql) | 4060 | `20261227100400_share_trade_rpcs.sql` |
| [part28.sql](part28.sql) | 791 | `20261227100400_share_trade_rpcs.sql` |
| [part29.sql](part29.sql) | 1689 | `20261227100500_share_holding_summary.sql` |
| [part30.sql](part30.sql) | 6232 | `20261231100000_admin_share_amount_value.sql` |

After running all parts, verify with:

```sql
select proname from pg_proc where proname in ('get_share_candles','get_share_market_summary','get_share_about','create_share_request','approve_share_request','get_my_share_holding_summary','admin_set_share_amount_and_value');
select tablename from pg_publication_tables where pubname = 'supabase_realtime' and tablename in ('share_requests','share_request_messages');
```

Review `docs/ROLLBACK.md` before applying. Never paste production credentials into SQL files.
