-- Maida SACCO: extensions and domain enums.
-- Forward-only migration. Rollback plan: docs/ROLLBACK.md#20261202090000.

begin;

create extension if not exists pgcrypto with schema extensions;

do $$
begin
    create type public.app_role as enum (
        'member',
        'secretary',
        'treasurer',
        'board_chair',
        'control_committee',
        'admin'
    );
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.member_status as enum (
        'draft',
        'pending_review',
        'verified',
        'rejected',
        'suspended'
    );
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.request_status as enum (
        'pending',
        'confirmed',
        'rejected',
        'cancelled',
        'expired'
    );
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.cash_direction as enum ('in', 'out');
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.cash_category as enum (
        'share_purchase',
        'share_redemption',
        'deposit',
        'withdrawal',
        'expense',
        'income',
        'adjustment'
    );
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.share_kind as enum ('issue', 'redeem', 'reverse');
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.share_request_kind as enum ('purchase', 'redemption');
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.approval_status as enum ('pending', 'approved', 'rejected');
exception
    when duplicate_object then null;
end
$$;

do $$
begin
    create type public.approval_kind as enum (
        'share_redemption',
        'cash_outflow',
        'offer_price',
        'authorized_shares',
        'valuation_adjustment',
        'ledger_reversal'
    );
exception
    when duplicate_object then null;
end
$$;

-- Reusable updated_at trigger.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
    new.updated_at := clock_timestamp();
    return new;
end;
$$;

commit;
