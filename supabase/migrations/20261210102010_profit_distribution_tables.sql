-- Profit distribution (additive). No begin/commit.
create table if not exists public.profit_distributions (
  id uuid primary key default gen_random_uuid(),
  label text not null check (length(trim(label)) > 0),
  total_profit numeric(18, 2) not null check (total_profit > 0),
  total_shares bigint not null check (total_shares > 0),
  member_count integer not null default 0 check (member_count >= 0),
  distributed_amount numeric(18, 2) not null default 0,
  note text,
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now()
);

create table if not exists public.profit_distribution_lines (
  id uuid primary key default gen_random_uuid(),
  distribution_id uuid not null references public.profit_distributions (id) on delete cascade,
  member_id uuid not null references public.members (id),
  full_name text,
  phone text,
  shares bigint not null check (shares > 0),
  share_percent numeric(10, 6) not null check (share_percent >= 0),
  profit_amount numeric(18, 2) not null check (profit_amount >= 0),
  created_at timestamptz not null default now(),
  unique (distribution_id, member_id)
);

create index if not exists profit_dist_lines_dist_idx on public.profit_distribution_lines (distribution_id);
create index if not exists profit_dist_lines_member_idx on public.profit_distribution_lines (member_id, created_at desc);

alter table public.profit_distributions enable row level security;
alter table public.profit_distribution_lines enable row level security;
revoke all on public.profit_distributions from anon, authenticated;
revoke all on public.profit_distribution_lines from anon, authenticated;
grant select on public.profit_distributions to authenticated;
grant select on public.profit_distribution_lines to authenticated;

drop policy if exists profit_distributions_select on public.profit_distributions;
create policy profit_distributions_select on public.profit_distributions
for select to authenticated using (public.is_staff());
drop policy if exists profit_distribution_lines_select on public.profit_distribution_lines;
create policy profit_distribution_lines_select on public.profit_distribution_lines
for select to authenticated using (public.is_staff() or member_id = auth.uid());
