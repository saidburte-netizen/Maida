-- Maida SACCO: read models for the server-to-server API v1.
-- Rollback plan: docs/ROLLBACK.md#20261202091400.

begin;

-- Members updated after a cursor. Pagination is by (updated_at, id) so a
-- member whose state changes during a sync is not skipped or repeated.
create or replace function public.get_members_for_api(
    p_updated_since timestamptz default null,
    p_after_id uuid default null,
    p_limit integer default 100
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_limit integer := least(greatest(coalesce(p_limit, 100), 1), 500);
    v_cursor_updated_at timestamptz;
    v_cursor_id uuid;
    v_result jsonb;
begin
    if p_after_id is not null then
        select m.updated_at, m.id into v_cursor_updated_at, v_cursor_id
        from public.members as m
        where m.id = p_after_id;
    end if;

    with page as (
        select
            m.id,
            m.member_no,
            m.status,
            m.updated_at,
            coalesce(h.shares, 0)::bigint as shares,
            s.current_share_value
        from public.members as m
        cross join public.share_state as s
        left join public.member_holdings as h on h.member_id = m.id
        where s.id = 1
          and (p_updated_since is null or m.updated_at > p_updated_since)
          and (
              p_after_id is null
              or (m.updated_at, m.id) > (v_cursor_updated_at, v_cursor_id)
          )
        order by m.updated_at, m.id
        limit v_limit
    )
    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'member_id', p.id,
                    'member_no', p.member_no,
                    'status', p.status,
                    'shares', p.shares,
                    'current_share_value', public.format_money(p.current_share_value),
                    'value', public.format_money(p.shares * p.current_share_value),
                    'updated_at', public.iso_utc(p.updated_at)
                )
                order by p.updated_at, p.id
            ),
            '[]'::jsonb
        ),
        'next_after_id', (
            select p.id from page as p order by p.updated_at desc, p.id desc limit 1
        )
    )
    into v_result
    from page as p;

    return v_result;
end;
$$;

create or replace function public.get_share_ledger_for_api(
    p_after_id bigint default null,
    p_limit integer default 100
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_limit integer := least(greatest(coalesce(p_limit, 100), 1), 500);
    v_result jsonb;
begin
    with page as (
        select
            l.id,
            l.member_id,
            m.member_no,
            l.kind,
            l.shares,
            l.price_per_share,
            l.amount,
            l.ref_request_id,
            l.reverses_ledger_id,
            l.created_at,
            l.created_by
        from public.share_ledger as l
        join public.members as m on m.id = l.member_id
        where p_after_id is null or l.id > p_after_id
        order by l.id
        limit v_limit
    )
    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'id', p.id,
                    'member_id', p.member_id,
                    'member_no', p.member_no,
                    'kind', p.kind,
                    'shares', p.shares,
                    'price_per_share', public.format_money(p.price_per_share),
                    'amount', public.format_money(p.amount),
                    'ref_request_id', p.ref_request_id,
                    'reverses_ledger_id', p.reverses_ledger_id,
                    'created_at', public.iso_utc(p.created_at),
                    'created_by', p.created_by
                )
                order by p.id
            ),
            '[]'::jsonb
        ),
        'next_after_id', (select max(p.id) from page as p)
    )
    into v_result
    from page as p;

    return v_result;
end;
$$;

create or replace function public.get_cash_ledger_for_api(
    p_after_id bigint default null,
    p_limit integer default 100
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_limit integer := least(greatest(coalesce(p_limit, 100), 1), 500);
    v_result jsonb;
begin
    with page as (
        select
            l.id,
            l.direction,
            l.category,
            l.amount,
            l.payment_ref,
            l.memo,
            l.ref_share_ledger_id,
            l.reverses_ledger_id,
            l.created_at,
            l.created_by
        from public.cash_ledger as l
        where p_after_id is null or l.id > p_after_id
        order by l.id
        limit v_limit
    )
    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'id', p.id,
                    'direction', p.direction,
                    'category', p.category,
                    'amount', public.format_money(p.amount),
                    'payment_ref', p.payment_ref,
                    'memo', p.memo,
                    'ref_share_ledger_id', p.ref_share_ledger_id,
                    'reverses_ledger_id', p.reverses_ledger_id,
                    'created_at', public.iso_utc(p.created_at),
                    'created_by', p.created_by
                )
                order by p.id
            ),
            '[]'::jsonb
        ),
        'next_after_id', (select max(p.id) from page as p)
    )
    into v_result
    from page as p;

    return v_result;
end;
$$;

revoke all on function public.get_members_for_api(timestamptz, uuid, integer)
    from public, anon, authenticated;
revoke all on function public.get_share_ledger_for_api(bigint, integer)
    from public, anon, authenticated;
revoke all on function public.get_cash_ledger_for_api(bigint, integer)
    from public, anon, authenticated;

grant execute on function public.get_members_for_api(timestamptz, uuid, integer)
    to service_role;
grant execute on function public.get_share_ledger_for_api(bigint, integer)
    to service_role;
grant execute on function public.get_cash_ledger_for_api(bigint, integer)
    to service_role;

commit;
