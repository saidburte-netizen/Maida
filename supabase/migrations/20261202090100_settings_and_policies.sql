-- Maida SACCO: configurable settings and versioned valuation policies.
-- Rollback plan: docs/ROLLBACK.md#20261202090100.

begin;

create table if not exists public.app_settings (
    key text primary key,
    value jsonb not null,
    description text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

drop trigger if exists app_settings_set_updated_at on public.app_settings;
create trigger app_settings_set_updated_at
before update on public.app_settings
for each row execute function public.set_updated_at();

create table if not exists public.valuation_policies (
    version integer primary key,
    code text not null unique,
    formula text not null,
    description text,
    active boolean not null default true,
    created_by uuid references auth.users (id),
    created_at timestamptz not null default now(),
    check (version > 0)
);

-- nav_v1: current_share_value = (pooled_cash + net_other_assets) / sold_shares,
-- rounded half-up to two decimals; equals offer_price while sold_shares = 0.
-- A future formula is a new row/version, never an edit of this row.
insert into public.valuation_policies (version, code, formula, description)
values (
    1,
    'nav_v1',
    'CASE WHEN sold_shares = 0 THEN offer_price ELSE round((pooled_cash + net_other_assets) / sold_shares, 2) END',
    'Net asset value per sold share with half-up rounding.'
)
on conflict (version) do nothing;

-- Launch defaults. seed.sql may override these before the first real member is
-- verified; afterwards they must be changed through approved RPCs.
insert into public.app_settings (key, value, description)
values
    ('currency', '"ETB"'::jsonb, 'Reporting currency'),
    ('offer_price_etb', '100.00'::jsonb, 'Launch face/offer price per share'),
    ('authorized_shares', '100000'::jsonb, 'Launch authorized share count'),
    ('approval_threshold_etb', '10000.00'::jsonb, 'Cash outflows above this need maker-checker'),
    ('id_rejection_retention_days', '30'::jsonb, 'Retention before rejected ID documents are deleted'),
    ('email_otp_fallback_enabled', 'false'::jsonb, 'Email OTP fallback flag'),
    ('organization_name', '"Maida SACCO"'::jsonb, 'Legal trading name')
on conflict (key) do nothing;

commit;
