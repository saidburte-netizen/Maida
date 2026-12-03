-- Maida SACCO: support functions used only by trusted Edge Functions.
-- These are service_role-only; they are never part of the member/app contract.
-- Rollback plan: docs/ROLLBACK.md#20261202091300.

begin;

-- Atomic per-minute rate-limit counter. A single upsert avoids the read-then-
-- write race that a table-level implementation would have.
create or replace function public.consume_api_rate_limit(
    p_client_id uuid,
    p_window_start timestamptz
)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_count integer;
begin
    if p_client_id is null or p_window_start is null then
        raise exception 'validation_failed: client and window are required';
    end if;

    insert into public.api_rate_limits (client_id, window_start, request_count)
    values (p_client_id, date_trunc('minute', p_window_start), 1)
    on conflict (client_id, window_start) do update
    set request_count = public.api_rate_limits.request_count + 1
    returning request_count into v_count;

    return v_count;
end;
$$;

create or replace function public.touch_api_client(p_client_id uuid)
returns void
language sql
security definer
set search_path = public, pg_temp
as $$
    update public.api_clients
    set last_used_at = now()
    where id = p_client_id;
$$;

-- Read model for the integration API. Returns null when the member is unknown.
create or replace function public.get_member_holdings_for_api(p_member_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select jsonb_build_object(
        'member_id', m.id,
        'member_no', m.member_no,
        'status', m.status,
        'shares', coalesce(h.shares, 0),
        'current_share_value', public.format_money(s.current_share_value),
        'value', public.format_money(coalesce(h.shares, 0) * s.current_share_value),
        'as_of', public.iso_utc(s.updated_at),
        'version', s.version
    )
    from public.members as m
    cross join public.share_state as s
    left join public.member_holdings as h on h.member_id = m.id
    where m.id = p_member_id and s.id = 1;
$$;

-- Claim a batch of due outbox events for one dispatcher. SKIP LOCKED lets
-- several dispatcher instances run safely. Claiming increments attempts so a
-- crash still counts against the retry budget; delivery completion only marks
-- the result and schedules the next attempt.
create or replace function public.claim_outbox_events(
    p_limit integer default 50,
    p_lease_seconds integer default 60
)
returns setof public.outbox_events
language sql
security definer
set search_path = public, pg_temp
as $$
    update public.outbox_events as o
    set attempts = o.attempts + 1,
        next_attempt_at = now() + make_interval(
            secs => least(greatest(coalesce(p_lease_seconds, 60), 5), 3600)
        )
    from (
        select e.id
        from public.outbox_events as e
        where e.delivered_at is null
          and e.next_attempt_at <= now()
        order by e.next_attempt_at, e.created_at
        for update skip locked
        limit least(greatest(coalesce(p_limit, 50), 1), 200)
    ) as claimed
    where o.id = claimed.id
    returning o.*;
$$;

create or replace function public.complete_outbox_event(
    p_event_id uuid,
    p_delivered boolean,
    p_error text default null,
    p_next_attempt_at timestamptz default null
)
returns public.outbox_events
language sql
security definer
set search_path = public, pg_temp
as $$
    update public.outbox_events
    set delivered_at = case when p_delivered then now() else delivered_at end,
        last_error = case
            when p_delivered then null
            else left(coalesce(p_error, 'delivery failed'), 2000)
        end,
        next_attempt_at = case
            when p_delivered then next_attempt_at
            else coalesce(p_next_attempt_at, now())
        end
    where id = p_event_id
    returning *;
$$;

revoke all on function public.consume_api_rate_limit(uuid, timestamptz)
    from public, anon, authenticated;
revoke all on function public.touch_api_client(uuid)
    from public, anon, authenticated;
revoke all on function public.get_member_holdings_for_api(uuid)
    from public, anon, authenticated;
revoke all on function public.claim_outbox_events(integer, integer)
    from public, anon, authenticated;
revoke all on function public.complete_outbox_event(uuid, boolean, text, timestamptz)
    from public, anon, authenticated;

grant execute on function public.consume_api_rate_limit(uuid, timestamptz) to service_role;
grant execute on function public.touch_api_client(uuid) to service_role;
grant execute on function public.get_member_holdings_for_api(uuid) to service_role;
grant execute on function public.claim_outbox_events(integer, integer) to service_role;
grant execute on function public.complete_outbox_event(uuid, boolean, text, timestamptz)
    to service_role;

commit;
