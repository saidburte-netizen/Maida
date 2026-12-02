begin;

create table if not exists public.valuation_policies (
  code text not null,
  version int not null,
  formula text not null,
  active boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (code, version)
);

create table if not exists public.share_state (
  id int primary key check (id = 1),
  version bigint not null default 1,
  authorized_shares int not null check (authorized_shares >= 0),
  sold_shares int not null default 0 check (sold_shares >= 0),
  offer_price numeric(18,2) not null check (offer_price >= 0),
  pooled_cash numeric(18,2) not null default 0,
  sold_value numeric(18,2) not null default 0,
  net_other_assets numeric(18,2) not null default 0,
  policy_version int not null default 1,
  updated_at timestamptz not null default now(),
  constraint share_state_remaining_nonnegative check (authorized_shares - sold_shares >= 0)
);

create table if not exists public.share_snapshots (
  version bigint primary key,
  as_of timestamptz not null,
  currency text not null default 'ETB',
  authorized_shares int not null,
  sold_shares int not null,
  remaining_shares int not null,
  offer_price numeric(18,2) not null,
  sold_value numeric(18,2) not null,
  remaining_value numeric(18,2) not null,
  pooled_cash numeric(18,2) not null,
  current_share_value numeric(18,2) not null,
  policy_code text not null default 'nav_v1',
  policy_version int not null default 1
);

create table if not exists public.share_ledger (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id),
  kind text not null check (kind in ('issue','redeem','reverse')),
  shares int not null check (shares <> 0),
  price_per_share numeric(18,2) not null check (price_per_share >= 0),
  amount numeric(18,2) not null,
  ref_request_id uuid,
  idempotency_key uuid unique,
  external_id text,
  created_by uuid references public.members(id),
  created_at timestamptz not null default now()
);

create table if not exists public.cash_ledger (
  id uuid primary key default gen_random_uuid(),
  direction public.cash_direction not null,
  category public.cash_category not null,
  amount numeric(18,2) not null check (amount >= 0),
  memo text,
  payment_ref text,
  ref_share_ledger_id uuid references public.share_ledger(id),
  idempotency_key uuid unique,
  external_id text,
  created_by uuid references public.members(id),
  created_at timestamptz not null default now()
);

create table if not exists public.member_holdings (
  member_id uuid primary key references public.members(id) on delete cascade,
  shares int not null default 0 check (shares >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.share_requests (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id),
  shares int not null check (shares > 0),
  status public.request_status not null default 'pending',
  idempotency_key uuid unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_share_ledger_created_at on public.share_ledger(created_at desc, id desc);
create index if not exists idx_cash_ledger_created_at on public.cash_ledger(created_at desc, id desc);
create index if not exists idx_share_ledger_member on public.share_ledger(member_id);
create index if not exists idx_share_requests_member on public.share_requests(member_id);

commit;
