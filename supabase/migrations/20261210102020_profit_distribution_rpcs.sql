-- Profit distribution RPCs. No begin/commit.
create or replace function public.create_profit_distribution(
  p_label text,
  p_total_profit numeric,
  p_note text default null
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_staff(array['admin','board_chair','finance_manager']::public.app_role[]);
  v_dist public.profit_distributions;
  v_total_shares bigint;
  v_member_count integer;
  v_distributed numeric(18,2);
begin
  if nullif(btrim(p_label),'') is null then raise exception 'validation_failed: label is required'; end if;
  if p_total_profit is null or p_total_profit <= 0 then raise exception 'validation_failed: total profit must be positive'; end if;

  select coalesce(sum(h.shares),0) into v_total_shares
  from public.member_holdings h
  where h.shares > 0;
  if v_total_shares <= 0 then raise exception 'validation_failed: no member shares found'; end if;

  insert into public.profit_distributions(label,total_profit,total_shares,created_by,note)
  values (btrim(p_label), public.round_half_up(p_total_profit,2), v_total_shares, v_uid, nullif(btrim(p_note),''))
  returning * into v_dist;

  insert into public.profit_distribution_lines(
    distribution_id, member_id, full_name, phone, shares, share_percent, profit_amount
  )
  select
    v_dist.id,
    h.member_id,
    m.full_name,
    m.phone,
    h.shares,
    public.round_half_up((h.shares::numeric / v_total_shares::numeric) * 100, 6),
    public.round_half_up((h.shares::numeric / v_total_shares::numeric) * p_total_profit, 2)
  from public.member_holdings h
  join public.members m on m.id = h.member_id
  where h.shares > 0;

  select count(*), coalesce(sum(profit_amount),0)
    into v_member_count, v_distributed
  from public.profit_distribution_lines
  where distribution_id = v_dist.id;

  update public.profit_distributions
  set member_count = v_member_count,
      distributed_amount = v_distributed
  where id = v_dist.id
  returning * into v_dist;

  perform public.write_audit(v_uid,'profit.distributed','profit_distributions',v_dist.id::text,null,to_jsonb(v_dist),null);
  return jsonb_build_object('distribution', to_jsonb(v_dist));
end;
$$;

create or replace function public.list_profit_distributions()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
begin
  if not public.is_staff() then raise exception 'forbidden: staff only'; end if;
  return coalesce((
    select jsonb_agg(to_jsonb(d) order by d.created_at desc)
    from public.profit_distributions d
  ), '[]'::jsonb);
end;
$$;

create or replace function public.get_profit_distribution(p_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := public.require_auth();
  v_dist public.profit_distributions;
begin
  if not public.is_staff() then raise exception 'forbidden: staff only'; end if;
  select * into v_dist from public.profit_distributions where id = p_id;
  if not found then raise exception 'validation_failed: distribution not found'; end if;
  return jsonb_build_object(
    'distribution', to_jsonb(v_dist),
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'member_id', l.member_id,
        'full_name', l.full_name,
        'phone', l.phone,
        'shares', l.shares,
        'share_percent', l.share_percent,
        'profit_amount', public.format_money(l.profit_amount)
      ) order by l.shares desc, l.full_name asc)
      from public.profit_distribution_lines l
      where l.distribution_id = p_id
    ), '[]'::jsonb)
  );
end;
$$;

revoke all on function public.create_profit_distribution(text, numeric, text) from public, anon;
revoke all on function public.list_profit_distributions() from public, anon;
revoke all on function public.get_profit_distribution(uuid) from public, anon;
grant execute on function public.create_profit_distribution(text, numeric, text) to authenticated, service_role;
grant execute on function public.list_profit_distributions() to authenticated, service_role;
grant execute on function public.get_profit_distribution(uuid) to authenticated, service_role;
