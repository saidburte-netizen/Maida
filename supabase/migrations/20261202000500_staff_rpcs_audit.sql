begin;

create table if not exists public.approvals (
  id uuid primary key default gen_random_uuid(),
  action text not null,
  payload jsonb not null,
  requested_by uuid not null references public.members(id),
  approved_by uuid references public.members(id),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.audit_log (
  id uuid primary key default gen_random_uuid(),
  actor uuid,
  action text not null,
  entity text not null,
  before jsonb,
  after jsonb,
  request_id uuid,
  created_at timestamptz not null default now()
);

create table if not exists public.outbox_events (
  id uuid primary key default gen_random_uuid(),
  event_type text not null,
  payload jsonb not null,
  created_at timestamptz not null default now(),
  delivered_at timestamptz,
  attempts int not null default 0
);

create table if not exists public.api_clients (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  hashed_key text not null,
  scopes text[] not null default '{}',
  active boolean not null default true,
  last_used_at timestamptz,
  created_at timestamptz not null default now()
);

create or replace function public.prevent_ledger_mutation()
returns trigger language plpgsql as $$
begin
  raise exception 'validation_failed: ledgers/snapshots/audit are append-only';
end; $$;

drop trigger if exists no_update_share_ledger on public.share_ledger;
create trigger no_update_share_ledger before update or delete on public.share_ledger for each row execute function public.prevent_ledger_mutation();
drop trigger if exists no_update_cash_ledger on public.cash_ledger;
create trigger no_update_cash_ledger before update or delete on public.cash_ledger for each row execute function public.prevent_ledger_mutation();
drop trigger if exists no_update_share_snapshots on public.share_snapshots;
create trigger no_update_share_snapshots before update or delete on public.share_snapshots for each row execute function public.prevent_ledger_mutation();
drop trigger if exists no_update_audit_log on public.audit_log;
create trigger no_update_audit_log before update or delete on public.audit_log for each row execute function public.prevent_ledger_mutation();

create or replace function public.log_audit(p_action text, p_entity text, p_before jsonb, p_after jsonb)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  insert into public.audit_log(actor, action, entity, before, after) values (auth.uid(), p_action, p_entity, p_before, p_after);
end; $$;

create or replace function public.list_pending_requests()
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform public.assert_role(array['treasurer','admin']::public.app_role[]);
  return coalesce((select jsonb_agg(to_jsonb(r) order by r.created_at asc) from public.share_requests r where r.status='pending'), '[]'::jsonb);
end; $$;

create or replace function public.confirm_share_purchase(p_request_id uuid, p_cash_received numeric, p_payment_ref text, p_idempotency_key uuid)
returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_req public.share_requests;
  v_state public.share_state;
  v_existing_share public.share_ledger;
  v_price numeric(18,2);
  v_amount numeric(18,2);
  v_share_ledger_id uuid;
  v_new_version bigint;
  v_csv numeric(18,2);
begin
  perform public.assert_role(array['treasurer','admin']::public.app_role[]);
  select * into v_existing_share from public.share_ledger where idempotency_key = p_idempotency_key;
  if found then return jsonb_build_object('status','ok','idempotent',true,'share_ledger_id',v_existing_share.id); end if;

  select * into v_req from public.share_requests where id = p_request_id for update;
  if not found then raise exception 'validation_failed: request not found'; end if;
  if v_req.status <> 'pending' then raise exception 'validation_failed: request not pending'; end if;

  select * into v_state from public.share_state where id=1 for update;
  if v_req.shares > (v_state.authorized_shares - v_state.sold_shares) then
    raise exception 'insufficient_remaining_shares';
  end if;
  v_price := v_state.offer_price;
  v_amount := round(v_req.shares * v_price, 2);
  if p_cash_received is null or round(p_cash_received,2) < v_amount then
    raise exception 'insufficient_cash';
  end if;

  insert into public.share_ledger(member_id, kind, shares, price_per_share, amount, ref_request_id, idempotency_key, created_by)
  values (v_req.member_id, 'issue', v_req.shares, v_price, v_amount, v_req.id, p_idempotency_key, auth.uid())
  returning id into v_share_ledger_id;

  insert into public.cash_ledger(direction, category, amount, memo, payment_ref, ref_share_ledger_id, idempotency_key, created_by)
  values ('in', 'share_purchase', v_amount, 'Share purchase', p_payment_ref, v_share_ledger_id, p_idempotency_key, auth.uid());

  insert into public.member_holdings(member_id, shares)
  values (v_req.member_id, v_req.shares)
  on conflict (member_id) do update set shares = public.member_holdings.shares + excluded.shares, updated_at=now();

  update public.share_requests set status='confirmed', updated_at=now() where id=v_req.id;

  v_new_version := v_state.version + 1;
  update public.share_state
    set version = v_new_version,
        sold_shares = sold_shares + v_req.shares,
        pooled_cash = pooled_cash + v_amount,
        sold_value = sold_value + v_amount,
        updated_at = now()
  where id=1
  returning public.current_share_value(pooled_cash, net_other_assets, sold_shares, offer_price) into v_csv;

  insert into public.share_snapshots(version, as_of, currency, authorized_shares, sold_shares, remaining_shares, offer_price, sold_value, remaining_value, pooled_cash, current_share_value, policy_code, policy_version)
  select s.version, s.updated_at, 'ETB', s.authorized_shares, s.sold_shares, (s.authorized_shares-s.sold_shares), s.offer_price, s.sold_value, (s.authorized_shares-s.sold_shares)*s.offer_price, s.pooled_cash, public.current_share_value(s.pooled_cash,s.net_other_assets,s.sold_shares,s.offer_price), 'nav_v1', s.policy_version
  from public.share_state s where s.id=1;

  perform public.log_audit('confirm_share_purchase','share_requests', to_jsonb(v_req), jsonb_build_object('request_id',v_req.id,'status','confirmed','share_ledger_id',v_share_ledger_id));
  insert into public.outbox_events(event_type, payload) values ('share.issued', jsonb_build_object('request_id',v_req.id,'member_id',v_req.member_id,'shares',v_req.shares,'amount',v_amount));

  return jsonb_build_object('status','ok','share_ledger_id',v_share_ledger_id,'version',v_new_version);
end;
$$;

-- Minimal stubs for remaining RPCs - to be completed with full business rules.
create or replace function public.reject_share_request(p_request_id uuid, p_reason text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare v_req public.share_requests;
begin
  perform public.assert_role(array['treasurer','admin']::public.app_role[]);
  update public.share_requests set status='rejected', updated_at=now() where id=p_request_id and status='pending' returning * into v_req;
  if not found then raise exception 'validation_failed: pending request not found'; end if;
  perform public.log_audit('reject_share_request','share_requests', null, to_jsonb(v_req));
  return to_jsonb(v_req);
end; $$;

create or replace function public.review_member(p_member_id uuid, p_decision text, p_note text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare v_member public.members; v_status public.member_status;
begin
  perform public.assert_role(array['secretary','admin']::public.app_role[]);
  if p_decision not in ('verified','rejected') then raise exception 'validation_failed: decision must be verified or rejected'; end if;
  v_status := p_decision::public.member_status;
  update public.members set status=v_status, reviewed_by=auth.uid(), reviewed_at=now(), updated_at=now() where id=p_member_id returning * into v_member;
  if not found then raise exception 'validation_failed: member not found'; end if;
  perform public.log_audit('review_member','members', null, jsonb_build_object('member_id',p_member_id,'decision',p_decision,'note',p_note));
  insert into public.outbox_events(event_type,payload) values (case when p_decision='verified' then 'member.verified' else 'member.rejected' end, jsonb_build_object('member_id',p_member_id));
  return to_jsonb(v_member);
end; $$;

create or replace function public.list_member_queue()
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform public.assert_role(array['secretary','admin']::public.app_role[]);
  return coalesce((select jsonb_agg(to_jsonb(m) order by m.created_at asc) from public.members m where m.status='pending_review'), '[]'::jsonb);
end; $$;

-- Placeholders for remaining contract RPCs; explicit errors prevent silent wrong behavior.
create or replace function public.redeem_shares(p_member_id uuid, p_shares int, p_idempotency_key uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform public.assert_role(array['treasurer','admin','board_chair']::public.app_role[]);
  raise exception 'approval_required: redeem_shares requires maker-checker implementation';
end; $$;

create or replace function public.post_cash_entry(p_category public.cash_category, p_direction public.cash_direction, p_amount numeric, p_memo text, p_idempotency_key uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform public.assert_role(array['treasurer','admin']::public.app_role[]);
  raise exception 'validation_failed: post_cash_entry not fully implemented in scaffold';
end; $$;

create or replace function public.list_approvals() returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
begin perform public.assert_role(array['board_chair','admin']::public.app_role[]); return coalesce((select jsonb_agg(to_jsonb(a) order by a.created_at desc) from public.approvals a),'[]'::jsonb); end; $$;
create or replace function public.approve_pending(p_approval_id uuid) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$ begin perform public.assert_role(array['board_chair','admin']::public.app_role[]); raise exception 'validation_failed: approve_pending not fully implemented in scaffold'; end; $$;
create or replace function public.reject_pending(p_approval_id uuid, p_reason text) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$ begin perform public.assert_role(array['board_chair','admin']::public.app_role[]); raise exception 'validation_failed: reject_pending not fully implemented in scaffold'; end; $$;
create or replace function public.set_offer_price(p_new_price numeric, p_reason text) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$ begin perform public.assert_role(array['board_chair','admin']::public.app_role[]); raise exception 'approval_required: set_offer_price requires maker-checker implementation'; end; $$;
create or replace function public.increase_authorized_shares(p_additional int, p_reason text) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$ begin perform public.assert_role(array['board_chair','admin']::public.app_role[]); raise exception 'approval_required: increase_authorized_shares requires maker-checker implementation'; end; $$;
create or replace function public.list_audit_log(p_limit int, p_before_id uuid) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
begin perform public.assert_role(array['control_committee','admin','board_chair','secretary','treasurer']::public.app_role[]); return coalesce((select jsonb_agg(to_jsonb(a) order by a.created_at desc) from public.audit_log a limit greatest(1,least(coalesce(p_limit,50),200))),'[]'::jsonb); end; $$;

commit;
