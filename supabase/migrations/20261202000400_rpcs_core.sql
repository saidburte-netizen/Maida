begin;

create or replace function public.current_share_value(p_pooled_cash numeric, p_net_other_assets numeric, p_sold_shares int, p_offer_price numeric)
returns numeric language sql immutable as $$
  select case when p_sold_shares = 0 then round(p_offer_price,2)
              else round((p_pooled_cash + p_net_other_assets) / p_sold_shares, 2)
         end;
$$;

create or replace function public.get_share_state()
returns jsonb
language sql
security definer
set search_path = public, pg_temp
as $$
  select jsonb_build_object(
    'version', s.version,
    'as_of', to_char(s.updated_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
    'currency', 'ETB',
    'authorized_shares', s.authorized_shares,
    'sold_shares', s.sold_shares,
    'remaining_shares', (s.authorized_shares - s.sold_shares),
    'offer_price', to_char(s.offer_price, 'FM9999999999990.00'),
    'sold_value', to_char(s.sold_value, 'FM9999999999990.00'),
    'remaining_value', to_char((s.authorized_shares - s.sold_shares) * s.offer_price, 'FM9999999999990.00'),
    'pooled_cash', to_char(s.pooled_cash, 'FM9999999999990.00'),
    'current_share_value', to_char(public.current_share_value(s.pooled_cash, s.net_other_assets, s.sold_shares, s.offer_price), 'FM9999999999990.00'),
    'policy', jsonb_build_object('code','nav_v1','version',s.policy_version)
  )
  from public.share_state s where s.id = 1;
$$;

create or replace function public.get_share_history(p_limit int, p_before_version bigint)
returns jsonb
language sql
security definer
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_agg(row_to_json(t)::jsonb), '[]'::jsonb) from (
    select version,
           to_char(as_of at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"') as as_of,
           currency, authorized_shares, sold_shares, remaining_shares,
           to_char(offer_price,'FM9999999999990.00') as offer_price,
           to_char(sold_value,'FM9999999999990.00') as sold_value,
           to_char(remaining_value,'FM9999999999990.00') as remaining_value,
           to_char(pooled_cash,'FM9999999999990.00') as pooled_cash,
           to_char(current_share_value,'FM9999999999990.00') as current_share_value,
           jsonb_build_object('code',policy_code,'version',policy_version) as policy
    from public.share_snapshots
    where (p_before_version is null or version < p_before_version)
    order by version desc
    limit greatest(1, least(coalesce(p_limit, 50), 200))
  ) t;
$$;

create or replace function public.assert_role(p_roles public.app_role[])
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null then
    raise exception 'forbidden: not authenticated';
  end if;
  if not exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid() and sr.role = any(p_roles)
  ) then
    raise exception 'forbidden: insufficient role';
  end if;
end;
$$;

create or replace function public.complete_registration(
  p_full_name text, p_email text, p_town text, p_occupation text, p_referrer_member_no text, p_id_photo_path text
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_ref uuid;
  v_member public.members;
begin
  if auth.uid() is null then raise exception 'forbidden: not authenticated'; end if;
  if coalesce(trim(p_full_name),'') = '' then raise exception 'validation_failed: full name required'; end if;
  if p_referrer_member_no is not null and trim(p_referrer_member_no) <> '' then
    select id into v_ref from public.members where member_no = trim(p_referrer_member_no);
  end if;
  update public.members
    set full_name = trim(p_full_name),
        email = nullif(trim(p_email),''),
        town = nullif(trim(p_town),''),
        occupation = nullif(trim(p_occupation),''),
        referrer_member_id = v_ref,
        id_photo_path = nullif(trim(p_id_photo_path),''),
        status = 'pending_review',
        updated_at = now()
  where id = auth.uid()
  returning * into v_member;
  return to_jsonb(v_member);
end;
$$;

create or replace function public.get_my_profile()
returns jsonb language sql security definer set search_path = public, pg_temp as $$
  select to_jsonb(m) from public.members m where m.id = auth.uid();
$$;

create or replace function public.get_my_holdings()
returns jsonb language sql security definer set search_path = public, pg_temp as $$
  select coalesce(to_jsonb(h), jsonb_build_object('member_id', auth.uid(), 'shares', 0))
  from public.member_holdings h where h.member_id = auth.uid();
$$;

create or replace function public.request_share_purchase(p_shares int, p_idempotency_key uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_existing public.share_requests;
  v_member public.members;
  v_state public.share_state;
  v_req public.share_requests;
begin
  if auth.uid() is null then raise exception 'forbidden: not authenticated'; end if;
  select * into v_member from public.members where id = auth.uid();
  if v_member.status <> 'verified' then raise exception 'not_verified: member must be verified'; end if;
  if p_shares is null or p_shares <= 0 then raise exception 'validation_failed: shares must be positive'; end if;
  select * into v_existing from public.share_requests where idempotency_key = p_idempotency_key;
  if found then return to_jsonb(v_existing); end if;
  select * into v_state from public.share_state where id=1 for share;
  if p_shares > (v_state.authorized_shares - v_state.sold_shares) then
    raise exception 'insufficient_remaining_shares';
  end if;
  insert into public.share_requests(member_id, shares, status, idempotency_key)
  values (auth.uid(), p_shares, 'pending', p_idempotency_key)
  returning * into v_req;
  return to_jsonb(v_req);
end;
$$;

create or replace function public.list_my_requests()
returns jsonb language sql security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at desc), '[]'::jsonb)
  from public.share_requests r where r.member_id = auth.uid();
$$;

create or replace function public.list_my_transactions(p_limit int, p_before_id uuid)
returns jsonb language sql security definer set search_path = public, pg_temp as $$
  with tx as (
    select id, created_at, 'share'::text as kind, to_jsonb(sl) as payload
    from public.share_ledger sl where sl.member_id = auth.uid()
    union all
    select c.id, c.created_at, 'cash'::text as kind, to_jsonb(c) as payload
    from public.cash_ledger c
    where c.ref_share_ledger_id in (select id from public.share_ledger where member_id = auth.uid())
  )
  select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) from (
    select * from tx
    where (p_before_id is null or id <> p_before_id)
    order by created_at desc
    limit greatest(1, least(coalesce(p_limit,50), 200))
  ) t;
$$;

commit;
