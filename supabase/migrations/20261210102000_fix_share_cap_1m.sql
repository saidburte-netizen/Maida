-- Ensure default authorized share cap is 1,000,000 (additive/safe).
update public.share_state
set authorized_shares = 1000000,
    updated_at = now()
where id = 1
  and authorized_shares = 1000
  and sold_shares <= 1000000;
