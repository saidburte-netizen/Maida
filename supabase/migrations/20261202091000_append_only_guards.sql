-- Maida SACCO: append-only guards. Corrections must be new reverse entries.
-- These triggers also fire for the table owner and service role.
-- Rollback plan: docs/ROLLBACK.md#20261202091000.

begin;

create or replace function public.block_ledger_mutation()
returns trigger
language plpgsql
as $$
begin
    raise exception 'forbidden: % is append-only', tg_table_name;
end;
$$;

drop trigger if exists share_ledger_block_update on public.share_ledger;
create trigger share_ledger_block_update
before update on public.share_ledger
for each row execute function public.block_ledger_mutation();

drop trigger if exists share_ledger_block_delete on public.share_ledger;
create trigger share_ledger_block_delete
before delete on public.share_ledger
for each row execute function public.block_ledger_mutation();

drop trigger if exists cash_ledger_block_update on public.cash_ledger;
create trigger cash_ledger_block_update
before update on public.cash_ledger
for each row execute function public.block_ledger_mutation();

drop trigger if exists cash_ledger_block_delete on public.cash_ledger;
create trigger cash_ledger_block_delete
before delete on public.cash_ledger
for each row execute function public.block_ledger_mutation();

drop trigger if exists share_snapshots_block_update on public.share_snapshots;
create trigger share_snapshots_block_update
before update on public.share_snapshots
for each row execute function public.block_ledger_mutation();

drop trigger if exists share_snapshots_block_delete on public.share_snapshots;
create trigger share_snapshots_block_delete
before delete on public.share_snapshots
for each row execute function public.block_ledger_mutation();

drop trigger if exists audit_log_block_update on public.audit_log;
create trigger audit_log_block_update
before update on public.audit_log
for each row execute function public.block_ledger_mutation();

drop trigger if exists audit_log_block_delete on public.audit_log;
create trigger audit_log_block_delete
before delete on public.audit_log
for each row execute function public.block_ledger_mutation();

commit;
