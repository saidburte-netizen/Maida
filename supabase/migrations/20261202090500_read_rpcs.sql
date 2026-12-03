-- Maida SACCO: read-only RPCs consumed by the app.
-- Rollback plan: docs/ROLLBACK.md#20261202090500.

begin;

create or replace function public.get_share_state()
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select jsonb_build_object(
        'version', s.version,
        'as_of', public.iso_utc(s.updated_at),
        'currency', public.setting_text('currency', 'ETB'),
        'authorized_shares', s.authorized_shares,
        'sold_shares', s.sold_shares,
        'remaining_shares', s.authorized_shares - s.sold_shares,
        'offer_price', public.format_money(s.offer_price),
        'sold_value', public.format_money(s.sold_value),
        'remaining_value', public.format_money(
            (s.authorized_shares - s.sold_shares) * s.offer_price
        ),
        'pooled_cash', public.format_money(s.pooled_cash),
        'current_share_value', public.format_money(s.current_share_value),
        'policy', jsonb_build_object(
            'code', s.policy_code,
            'version', s.policy_version
        )
    )
    from public.share_state as s
    where s.id = 1
      and public.require_state_reader() is not null;
$$;

create or replace function public.get_share_history(
    p_limit integer default 50,
    p_before_version bigint default null
)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    with guard as (
        select public.require_state_reader() as reader_id
    ),
    history as (
        select
            h.version,
            h.as_of,
            h.authorized_shares,
            h.sold_shares,
            h.remaining_shares,
            h.offer_price,
            h.sold_value,
            h.remaining_value,
            h.pooled_cash,
            h.net_other_assets,
            h.current_share_value,
            h.policy_code,
            h.policy_version
        from public.share_snapshots as h
        cross join guard as g
        where g.reader_id is not null
          and (p_before_version is null or h.version < p_before_version)
        order by h.version desc
        limit least(greatest(coalesce(p_limit, 50), 1), 200)
    )
    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'version', h.version,
                    'as_of', public.iso_utc(h.as_of),
                    'authorized_shares', h.authorized_shares,
                    'sold_shares', h.sold_shares,
                    'remaining_shares', h.remaining_shares,
                    'offer_price', public.format_money(h.offer_price),
                    'sold_value', public.format_money(h.sold_value),
                    'remaining_value', public.format_money(h.remaining_value),
                    'pooled_cash', public.format_money(h.pooled_cash),
                    'net_other_assets', public.format_money(h.net_other_assets),
                    'current_share_value', public.format_money(h.current_share_value),
                    'policy', jsonb_build_object(
                        'code', h.policy_code,
                        'version', h.policy_version
                    )
                )
                order by h.version desc
            ),
            '[]'::jsonb
        )
    )
    from history as h;
$$;

create or replace function public.get_my_profile()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_profile jsonb;
begin
    select jsonb_build_object(
        'id', m.id,
        'member_no', m.member_no,
        'full_name', m.full_name,
        'phone', m.phone,
        'email', m.email,
        'town', m.town,
        'occupation', m.occupation,
        'referrer_member_no', ref.member_no,
        'id_photo_path', m.id_photo_path,
        'status', m.status,
        'external_id', m.external_id,
        'created_at', public.iso_utc(m.created_at),
        'updated_at', public.iso_utc(m.updated_at),
        'roles', coalesce(
            (
                select jsonb_agg(sr.role order by sr.role)
                from public.staff_roles as sr
                where sr.user_id = m.id
            ),
            '[]'::jsonb
        )
    )
    into v_profile
    from public.members as m
    left join public.members as ref on ref.id = m.referrer_member_id
    where m.id = v_uid;

    return v_profile;
end;
$$;

create or replace function public.get_my_holdings()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_result jsonb;
begin
    select jsonb_build_object(
        'member_id', m.id,
        'member_no', m.member_no,
        'shares', coalesce(h.shares, 0),
        'current_share_value', public.format_money(s.current_share_value),
        'value', public.format_money(coalesce(h.shares, 0) * s.current_share_value),
        'as_of', public.iso_utc(s.updated_at),
        'version', s.version
    )
    into v_result
    from public.members as m
    cross join public.share_state as s
    left join public.member_holdings as h on h.member_id = m.id
    where m.id = v_uid and s.id = 1;

    return v_result;
end;
$$;

create or replace function public.list_my_requests()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_result jsonb;
begin
    select jsonb_build_object(
        'items',
        coalesce(
            (
                select jsonb_agg(
                    jsonb_build_object(
                        'id', r.id,
                        'kind', r.kind,
                        'shares', r.shares,
                        'status', r.status,
                        'price_per_share', public.format_money(r.price_per_share),
                        'amount', public.format_money(r.amount),
                        'cash_received', case
                            when r.cash_received is null then null
                            else public.format_money(r.cash_received)
                        end,
                        'payment_ref', r.payment_ref,
                        'rejection_reason', r.rejection_reason,
                        'approval_id', r.approval_id,
                        'share_ledger_id', r.share_ledger_id,
                        'cash_ledger_id', r.cash_ledger_id,
                        'created_at', public.iso_utc(r.created_at),
                        'reviewed_at', case
                            when r.reviewed_at is null then null
                            else public.iso_utc(r.reviewed_at)
                        end
                    )
                    order by r.created_at desc
                )
                from public.share_requests as r
                where r.member_id = v_uid
            ),
            '[]'::jsonb
        )
    )
    into v_result;

    return v_result;
end;
$$;

create or replace function public.list_my_transactions(
    p_limit integer default 50,
    p_before_id bigint default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_result jsonb;
begin
    with transactions as (
        select
            'share'::text as transaction_type,
            sl.id as sort_id,
            sl.id as share_ledger_id,
            null::bigint as cash_ledger_id,
            sl.kind::text as share_kind,
            null::text as direction,
            null::public.cash_category as category,
            sl.shares,
            sl.price_per_share,
            sl.amount,
            null::numeric as cash_amount,
            null::text as memo,
            null::text as payment_ref,
            sl.ref_request_id,
            sl.created_at
        from public.share_ledger as sl
        where sl.member_id = v_uid

        union all

        select
            'cash'::text,
            cl.id,
            null::bigint,
            cl.id,
            null::text,
            cl.direction::text,
            cl.category,
            null::bigint,
            null::numeric,
            null::numeric,
            cl.amount,
            cl.memo,
            cl.payment_ref,
            null::uuid,
            cl.created_at
        from public.cash_ledger as cl
        where cl.ref_share_ledger_id in (
            select sl.id
            from public.share_ledger as sl
            where sl.member_id = v_uid
        )
    ),
    cursor_row as (
        select
            c.created_at,
            c.sort_id,
            c.transaction_type
        from transactions as c
        where p_before_id is not null
          and (
              c.share_ledger_id = p_before_id
              or c.cash_ledger_id = p_before_id
          )
        limit 1
    ),
    page as (
        select t.*
        from transactions as t
        left join cursor_row as c on true
        where p_before_id is null
          or (
              c.sort_id is not null
              and (t.created_at, t.sort_id, t.transaction_type)
                  < (c.created_at, c.sort_id, c.transaction_type)
          )
        order by t.created_at desc, t.sort_id desc, t.transaction_type desc
        limit least(greatest(coalesce(p_limit, 50), 1), 200)
    )
    select jsonb_build_object(
        'items',
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'type', p.transaction_type,
                    'share_ledger_id', p.share_ledger_id,
                    'cash_ledger_id', p.cash_ledger_id,
                    'share_kind', p.share_kind,
                    'direction', p.direction,
                    'category', p.category,
                    'shares', p.shares,
                    'price_per_share', case
                        when p.price_per_share is null then null
                        else public.format_money(p.price_per_share)
                    end,
                    'amount', public.format_money(p.amount),
                    'cash_amount', case
                        when p.cash_amount is null then null
                        else public.format_money(p.cash_amount)
                    end,
                    'memo', p.memo,
                    'payment_ref', p.payment_ref,
                    'request_id', p.ref_request_id,
                    'created_at', public.iso_utc(p.created_at)
                )
                order by p.created_at desc, p.sort_id desc
            ),
            '[]'::jsonb
        )
    )
    into v_result
    from page as p;

    return v_result;
end;
$$;

grant execute on function public.get_share_state() to anon, authenticated, service_role;
grant execute on function public.get_share_history(integer, bigint) to anon, authenticated, service_role;
grant execute on function public.get_my_profile() to authenticated, service_role;
grant execute on function public.get_my_holdings() to authenticated, service_role;
grant execute on function public.list_my_requests() to authenticated, service_role;
grant execute on function public.list_my_transactions(integer, bigint) to authenticated, service_role;

commit;
