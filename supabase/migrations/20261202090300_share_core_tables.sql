-- Maida SACCO: share state, append-only ledgers, holdings, requests,
-- approvals, snapshots, audit, outbox and API-client tables.
-- Rollback plan: docs/ROLLBACK.md#20261202090300.

begin;

create table if not exists public.share_state (
    id smallint primary key default 1,
    version bigint not null default 1,
    authorized_shares bigint not null,
    sold_shares bigint not null,
    offer_price numeric(18, 2) not null,
    pooled_cash numeric(18, 2) not null,
    sold_value numeric(18, 2) not null,
    net_other_assets numeric(18, 2) not null default 0,
    current_share_value numeric(18, 2) not null,
    policy_code text not null default 'nav_v1',
    policy_version integer not null references public.valuation_policies (version),
    updated_at timestamptz not null default now(),
    constraint share_state_singleton check (id = 1),
    constraint share_state_authorized_nonnegative check (authorized_shares >= 0),
    constraint share_state_sold_nonnegative check (sold_shares >= 0),
    constraint share_state_offer_positive check (offer_price > 0),
    constraint share_state_cash_nonnegative check (pooled_cash >= 0),
    constraint share_state_not_oversold check (sold_shares <= authorized_shares)
);

insert into public.share_state (
    id,
    version,
    authorized_shares,
    sold_shares,
    offer_price,
    pooled_cash,
    sold_value,
    net_other_assets,
    current_share_value,
    policy_code,
    policy_version
)
values (1, 1, 100000, 0, 100.00, 0, 0, 0, 100.00, 'nav_v1', 1)
on conflict (id) do nothing;

create table if not exists public.share_requests (
    id uuid primary key default gen_random_uuid(),
    member_id uuid not null references public.members (id) on delete cascade,
    kind public.share_request_kind not null default 'purchase',
    shares bigint not null check (shares > 0),
    status public.request_status not null default 'pending',
    price_per_share numeric(18, 2) not null check (price_per_share > 0),
    amount numeric(18, 2) not null check (amount > 0),
    idempotency_key uuid not null unique,
    approval_id uuid,
    share_ledger_id bigint,
    cash_ledger_id bigint,
    cash_received numeric(18, 2),
    payment_ref text,
    reviewed_by uuid references auth.users (id),
    reviewed_at timestamptz,
    rejection_reason text,
    external_id text unique,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint share_requests_cash_received_nonnegative
        check (cash_received is null or cash_received >= 0)
);

create index if not exists share_requests_member_idx
    on public.share_requests (member_id, created_at desc);
create index if not exists share_requests_status_idx
    on public.share_requests (status, created_at desc);

drop trigger if exists share_requests_set_updated_at on public.share_requests;
create trigger share_requests_set_updated_at
before update on public.share_requests
for each row execute function public.set_updated_at();

create table if not exists public.approvals (
    id uuid primary key default gen_random_uuid(),
    kind public.approval_kind not null,
    status public.approval_status not null default 'pending',
    requested_by uuid not null references auth.users (id),
    approved_by uuid references auth.users (id),
    request_id uuid references public.share_requests (id),
    payload jsonb not null,
    threshold_reason text,
    reason text,
    decided_at timestamptz,
    created_at timestamptz not null default now(),
    constraint approvals_not_self_decided
        check (approved_by is null or approved_by <> requested_by)
);

create index if not exists approvals_status_idx
    on public.approvals (status, created_at);
create index if not exists approvals_requester_idx
    on public.approvals (requested_by, created_at desc);
create unique index if not exists approvals_one_pending_price_idx
    on public.approvals (kind)
    where status = 'pending' and kind in ('offer_price', 'authorized_shares');

alter table public.share_requests
    add constraint share_requests_approval_fk
    foreign key (approval_id) references public.approvals (id);

create table if not exists public.share_ledger (
    id bigint generated always as identity primary key,
    member_id uuid not null references public.members (id),
    kind public.share_kind not null,
    shares bigint not null check (shares <> 0),
    price_per_share numeric(18, 2) not null check (price_per_share >= 0),
    amount numeric(18, 2) not null,
    ref_request_id uuid references public.share_requests (id),
    reverses_ledger_id bigint references public.share_ledger (id),
    idempotency_key uuid not null unique,
    external_id text unique,
    created_by uuid references auth.users (id),
    created_at timestamptz not null default now(),
    constraint share_ledger_amount_matches
        check (amount = round(shares * price_per_share, 2)),
    constraint share_ledger_reverse_link
        check ((kind = 'reverse') = (reverses_ledger_id is not null))
);

create index if not exists share_ledger_created_idx
    on public.share_ledger (created_at desc, id desc);
create index if not exists share_ledger_member_idx
    on public.share_ledger (member_id, created_at desc);
create index if not exists share_ledger_request_idx
    on public.share_ledger (ref_request_id);

create table if not exists public.cash_ledger (
    id bigint generated always as identity primary key,
    direction public.cash_direction not null,
    category public.cash_category not null,
    amount numeric(18, 2) not null check (amount > 0),
    memo text,
    payment_ref text,
    ref_share_ledger_id bigint references public.share_ledger (id),
    idempotency_key uuid not null unique,
    external_id text unique,
    created_by uuid references auth.users (id),
    created_at timestamptz not null default now()
);

create index if not exists cash_ledger_created_idx
    on public.cash_ledger (created_at desc, id desc);
create index if not exists cash_ledger_category_idx
    on public.cash_ledger (category, created_at desc);

alter table public.share_requests
    add constraint share_requests_share_ledger_fk
    foreign key (share_ledger_id) references public.share_ledger (id);

alter table public.share_requests
    add constraint share_requests_cash_ledger_fk
    foreign key (cash_ledger_id) references public.cash_ledger (id);

create table if not exists public.member_holdings (
    member_id uuid primary key references public.members (id) on delete cascade,
    shares bigint not null default 0 check (shares >= 0),
    updated_at timestamptz not null default now()
);

drop trigger if exists member_holdings_set_updated_at on public.member_holdings;
create trigger member_holdings_set_updated_at
before update on public.member_holdings
for each row execute function public.set_updated_at();

create table if not exists public.share_snapshots (
    id bigint generated always as identity primary key,
    version bigint not null unique,
    as_of timestamptz not null,
    authorized_shares bigint not null,
    sold_shares bigint not null,
    remaining_shares bigint not null,
    offer_price numeric(18, 2) not null,
    sold_value numeric(18, 2) not null,
    remaining_value numeric(18, 2) not null,
    pooled_cash numeric(18, 2) not null,
    net_other_assets numeric(18, 2) not null,
    current_share_value numeric(18, 2) not null,
    policy_code text not null,
    policy_version integer not null,
    created_at timestamptz not null default now()
);

create index if not exists share_snapshots_version_idx
    on public.share_snapshots (version desc);

-- Initial snapshot must match the initial share_state row (invariant check).
insert into public.share_snapshots (
    version,
    as_of,
    authorized_shares,
    sold_shares,
    remaining_shares,
    offer_price,
    sold_value,
    remaining_value,
    pooled_cash,
    net_other_assets,
    current_share_value,
    policy_code,
    policy_version
)
select
    s.version,
    s.updated_at,
    s.authorized_shares,
    s.sold_shares,
    s.authorized_shares - s.sold_shares as remaining_shares,
    s.offer_price,
    s.sold_value,
    (s.authorized_shares - s.sold_shares) * s.offer_price as remaining_value,
    s.pooled_cash,
    s.net_other_assets,
    s.current_share_value,
    s.policy_code,
    s.policy_version
from public.share_state as s
where s.id = 1
on conflict (version) do nothing;

create table if not exists public.audit_log (
    id bigint generated always as identity primary key,
    actor uuid,
    action text not null,
    entity text not null,
    entity_id text,
    before jsonb,
    after jsonb,
    request_id uuid,
    created_at timestamptz not null default now()
);

create index if not exists audit_log_created_idx
    on public.audit_log (created_at desc, id desc);
create index if not exists audit_log_entity_idx
    on public.audit_log (entity, entity_id);

create table if not exists public.outbox_events (
    id uuid primary key default gen_random_uuid(),
    event_type text not null,
    payload jsonb not null,
    created_at timestamptz not null default now(),
    delivered_at timestamptz,
    attempts integer not null default 0 check (attempts >= 0),
    last_error text,
    next_attempt_at timestamptz not null default now()
);

create index if not exists outbox_events_pending_idx
    on public.outbox_events (next_attempt_at)
    where delivered_at is null;
create index if not exists outbox_events_delivered_idx
    on public.outbox_events (delivered_at);

create table if not exists public.idempotency_keys (
    key uuid primary key,
    operation text not null,
    actor uuid,
    response jsonb not null,
    created_at timestamptz not null default now()
);

create table if not exists public.api_clients (
    id uuid primary key default gen_random_uuid(),
    name text not null unique,
    hashed_key text not null unique,
    scopes text[] not null default '{}',
    active boolean not null default true,
    rate_limit_per_minute integer not null default 60 check (rate_limit_per_minute > 0),
    last_used_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

drop trigger if exists api_clients_set_updated_at on public.api_clients;
create trigger api_clients_set_updated_at
before update on public.api_clients
for each row execute function public.set_updated_at();

create table if not exists public.api_call_log (
    id bigint generated always as identity primary key,
    client_id uuid references public.api_clients (id),
    method text not null,
    path text not null,
    status_code integer not null,
    remote_ip text,
    user_agent text,
    created_at timestamptz not null default now()
);

create index if not exists api_call_log_client_idx
    on public.api_call_log (client_id, created_at desc);
create index if not exists api_call_log_created_idx
    on public.api_call_log (created_at desc);

create table if not exists public.api_rate_limits (
    client_id uuid not null references public.api_clients (id) on delete cascade,
    window_start timestamptz not null,
    request_count integer not null default 1 check (request_count >= 0),
    primary key (client_id, window_start)
);

commit;
