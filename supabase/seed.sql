-- Local/dev seed only. NEVER run in production.
-- Creates an admin user placeholder note: staff roles must be granted through admin function after auth user exists.
insert into public.valuation_policies (code, version, formula, active)
values ('nav_v1', 1, 'current_share_value=(pooled_cash+net_other_assets)/sold_shares; offer_price when sold_shares=0', true)
on conflict do nothing;

insert into public.share_state (id, version, authorized_shares, sold_shares, offer_price, pooled_cash, sold_value, net_other_assets, policy_version, updated_at)
values (1, 1, 100000, 0, 100.00, 0.00, 0.00, 0.00, 1, now())
on conflict (id) do nothing;

insert into public.share_snapshots (version, as_of, currency, authorized_shares, sold_shares, remaining_shares, offer_price, sold_value, remaining_value, pooled_cash, current_share_value, policy_code, policy_version)
select 1, now(), 'ETB', 100000, 0, 100000, 100.00, 0.00, 10000000.00, 0.00, 100.00, 'nav_v1', 1
where not exists (select 1 from public.share_snapshots where version = 1);
