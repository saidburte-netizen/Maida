-- Share price snapshots (append-only). No begin/commit.
create table if not exists public.share_price_snapshots (
  id uuid primary key default gen_random_uuid(),
  price numeric(14, 2) not null check (price > 0),
  basis text not null check (basis in ('offer', 'computed')),
  pooled_cash numeric(18, 2) not null,
  net_other_assets numeric(18, 2) not null default 0,
  sold_shares bigint not null default 0,
  published_at timestamptz not null default now(),
  published_by uuid references auth.users (id),
  reason text
);

create index if not exists share_price_snapshots_published_idx
  on public.share_price_snapshots (published_at desc);

alter table public.share_price_snapshots enable row level security;
revoke all on public.share_price_snapshots from anon, authenticated;
grant select on public.share_price_snapshots to authenticated;

drop policy if exists share_price_snapshots_select on public.share_price_snapshots;
create policy share_price_snapshots_select on public.share_price_snapshots
for select to authenticated
using (
  public.is_staff() or exists (
    select 1 from public.members as m
where m.id = auth.uid() and m.status = 'verified'
  )
);

insert into public.app_settings (key, value, description)
values ('price_update_hours', '24'::jsonb, 'Hours between published share price refreshes')
on conflict (key) do nothing;
