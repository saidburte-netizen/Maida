-- Maida SACCO: security hardening for platform gap-fill objects.
-- Safe to re-run.

begin;

-- Trigger helper: never directly callable by app roles.
revoke all on function public.apply_pool_disbursement_to_ledger()
    from public, anon, authenticated;

-- KYC documents are served only through the short-lived signed-URL Edge
-- Function. Direct staff SELECT on the private storage bucket is unnecessary
-- and bypasses the signed-URL audit point.
do $$
begin
    if to_regclass('storage.objects') is not null then
        execute 'drop policy if exists kyc_staff_select on storage.objects';
    end if;
end
$$;

commit;
