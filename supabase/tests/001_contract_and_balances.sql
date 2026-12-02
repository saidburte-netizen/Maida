begin;
select plan(4);

select ok(exists(select 1 from pg_proc where proname='get_share_state'), 'get_share_state exists');
select ok(exists(select 1 from pg_proc where proname='check_balances'), 'check_balances exists');
select is((select count(*)::int from public.check_balances()), 0, 'check_balances clean on seed');

-- contract shape smoke
select ok(((public.get_share_state() ? 'current_share_value') and (public.get_share_state() ? 'pooled_cash')), 'get_share_state has required keys');

select * from finish();
rollback;
