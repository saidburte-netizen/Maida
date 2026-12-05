-- Maida SACCO: audited annual results, EPS and VPS.
-- Forward-only and additive. Each PART is below 4 KB and can be pasted into
-- the Supabase SQL Editor separately. No applied migration is edited.

-- PART 1: approval kind, settings and share-basis helpers.
begin;

alter type public.approval_kind add value if not exists 'annual_results';

insert into public.app_settings (key, value, description)
values
    (
        'valuation_share_basis',
        '"authorized"'::jsonb,
        'EPS/VPS denominator: authorized or sold'
    ),
    (
        'fiscal_year_end_ethiopian',
        '"Sene 30"'::jsonb,
        'Ethiopian fiscal year-end label'
    )
on conflict (key) do nothing;

create or replace function public.round_half_up(
    p_value numeric,
    p_scale integer default 2
)
returns numeric
language sql
immutable
as $$
    select floor(p_value * power(10, p_scale) + 0.5)
        / power(10, p_scale);
$$;

create or replace function public.valuation_share_basis()
returns text
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_basis text := public.setting_text(
        'valuation_share_basis',
        'authorized'
    );
begin
    if v_basis not in ('authorized', 'sold') then
        raise exception 'validation_failed: valuation_share_basis must be authorized or sold';
    end if;
    return v_basis;
end;
$$;

revoke all on function public.round_half_up(numeric, integer)
    from public, anon, authenticated;
revoke all on function public.valuation_share_basis()
    from public, anon, authenticated;

commit;

-- PART 2: append-only annual results table.
begin;

create table if not exists public.annual_results (
    id uuid primary key default gen_random_uuid(),
    fiscal_year integer not null unique
        check (fiscal_year between 1900 and 9999),
    fiscal_year_end_date text not null
        check (length(btrim(fiscal_year_end_date)) > 0),
    audited_net_profit numeric(18, 2) not null,
    total_assets numeric(18, 2) not null check (total_assets >= 0),
    total_liabilities numeric(18, 2) not null
        check (total_liabilities >= 0),
    member_savings numeric(18, 2) not null check (member_savings >= 0),
    total_shares_at_year_end bigint not null
        check (total_shares_at_year_end >= 0),
    sold_shares_at_year_end bigint not null
        check (sold_shares_at_year_end >= 0),
    audit_report_ref text not null
        check (length(btrim(audit_report_ref)) between 1 and 500),
    status text not null default 'draft'
        check (status in (
            'draft', 'pending_approval', 'approved', 'rejected')),
    created_by uuid not null references auth.users (id),
    approved_by uuid references auth.users (id),
    approved_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint annual_results_savings_are_liabilities
        check (member_savings <= total_liabilities),
    constraint annual_results_checker
        check (approved_by is null or approved_by <> created_by)
);

alter table public.annual_results
    add column if not exists fiscal_year_end_date text not null
    default 'Sene 30';

alter table public.annual_results
    add column if not exists sold_shares_at_year_end bigint not null
    default 0 check (sold_shares_at_year_end >= 0);

create index if not exists annual_results_status_idx
    on public.annual_results (status, fiscal_year desc);

drop trigger if exists annual_results_set_updated_at on public.annual_results;
create trigger annual_results_set_updated_at
before update on public.annual_results
for each row execute function public.set_updated_at();

drop trigger if exists annual_results_block_approved_update
    on public.annual_results;
create trigger annual_results_block_approved_update
before update on public.annual_results
for each row when (old.status = 'approved')
execute function public.block_ledger_mutation();

drop trigger if exists annual_results_block_approved_delete
    on public.annual_results;
create trigger annual_results_block_approved_delete
before delete on public.annual_results
for each row when (old.status = 'approved')
execute function public.block_ledger_mutation();

alter table public.annual_results enable row level security;
revoke all on public.annual_results from anon, authenticated;
grant all on public.annual_results to service_role;

commit;

-- PART 3: validated annual-results inputs.
begin;

create or replace function public.validate_annual_results_input(
    p_fiscal_year integer,
    p_audited_net_profit numeric,
    p_total_assets numeric,
    p_total_liabilities numeric,
    p_member_savings numeric,
    p_total_shares_at_year_end bigint,
    p_audit_report_ref text
)
returns void
language plpgsql
immutable
as $$
begin
    if p_fiscal_year is null or p_fiscal_year < 1900 or p_fiscal_year > 9999 then
        raise exception 'validation_failed: fiscal year must be between 1900 and 9999';
    end if;
    if p_audited_net_profit is null
        or p_audited_net_profit <> round(p_audited_net_profit, 2) then
        raise exception 'validation_failed: net surplus / profit must have at most 2 decimals';
    end if;
    if p_total_assets is null or p_total_assets < 0
        or p_total_assets <> round(p_total_assets, 2) then
        raise exception 'validation_failed: total assets must be non-negative with at most 2 decimals';
    end if;
    if p_total_liabilities is null or p_total_liabilities < 0
        or p_total_liabilities <> round(p_total_liabilities, 2) then
        raise exception 'validation_failed: total liabilities must be non-negative with at most 2 decimals';
    end if;
    if p_member_savings is null or p_member_savings < 0
        or p_member_savings <> round(p_member_savings, 2) then
        raise exception 'validation_failed: member savings must be non-negative with at most 2 decimals';
    end if;
    if p_total_shares_at_year_end is null
        or p_total_shares_at_year_end < 0 then
        raise exception 'validation_failed: total shares at year end must be non-negative';
    end if;
    if p_member_savings > p_total_liabilities then
        raise exception 'validation_failed: member savings must be included in total liabilities';
    end if;
    if nullif(btrim(p_audit_report_ref), '') is null
        or length(btrim(p_audit_report_ref)) > 500 then
        raise exception 'validation_failed: audit report reference is required';
    end if;
end;
$$;

revoke all on function public.validate_annual_results_input(
    integer, numeric, numeric, numeric, numeric, bigint, text
) from public, anon, authenticated;

commit;

-- PART 4: record an audited draft and its pending approval.
begin;

create or replace function public.record_annual_results(
    p_fiscal_year integer,
    p_audited_net_profit numeric,
    p_total_assets numeric,
    p_total_liabilities numeric,
    p_member_savings numeric,
    p_total_shares_at_year_end bigint,
    p_audit_report_ref text,
    p_idempotency_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['treasurer', 'admin']::public.app_role[]
    );
    v_existing jsonb;
    v_row public.annual_results;
    v_approval public.approvals;
    v_response jsonb;
    v_sold_shares bigint;
    v_fiscal_end text;
begin
    if p_idempotency_key is null then
        raise exception 'validation_failed: idempotency key is required';
    end if;

    v_existing := public.idempotency_lookup(
        p_idempotency_key,
        'record_annual_results'
    );
    if v_existing is not null then
        return v_existing || jsonb_build_object('replayed', true);
    end if;

    perform public.validate_annual_results_input(
        p_fiscal_year,
        p_audited_net_profit,
        p_total_assets,
        p_total_liabilities,
        p_member_savings,
        p_total_shares_at_year_end,
        p_audit_report_ref
    );

    if exists (
        select 1 from public.annual_results as a
        where a.fiscal_year = p_fiscal_year
    ) then
        raise exception 'validation_failed: fiscal year already recorded';
    end if;

    select
        s.sold_shares,
        coalesce(
            public.setting_text('fiscal_year_end_ethiopian', 'Sene 30'),
            'Sene 30'
        )
    into v_sold_shares, v_fiscal_end
    from public.share_state as s
    where s.id = 1;

    if not found then
        raise exception 'validation_failed: share state is not initialized';
    end if;

    insert into public.annual_results (
        fiscal_year,
        fiscal_year_end_date,
        audited_net_profit,
        total_assets,
        total_liabilities,
        member_savings,
        total_shares_at_year_end,
        sold_shares_at_year_end,
        audit_report_ref,
        status,
        created_by
    )
    values (
        p_fiscal_year,
        v_fiscal_end,
        p_audited_net_profit,
        p_total_assets,
        p_total_liabilities,
        p_member_savings,
        p_total_shares_at_year_end,
        v_sold_shares,
        btrim(p_audit_report_ref),
        'draft',
        v_uid
    )
    returning * into v_row;

    insert into public.approvals (
        kind,
        status,
        requested_by,
        payload,
        threshold_reason
    )
    values (
        'annual_results',
        'pending',
        v_uid,
        jsonb_build_object(
            'annual_result_id', v_row.id,
            'fiscal_year', v_row.fiscal_year,
            'audit_report_ref', v_row.audit_report_ref
        ),
        'Second board/control approval required.'
    )
    returning * into v_approval;

    perform public.write_audit(
        v_uid,
        'annual_results.recorded',
        'annual_results',
        v_row.id::text,
        null,
        to_jsonb(v_row),
        v_approval.id
    );
    perform public.write_outbox(
        'annual_results.recorded',
        jsonb_build_object(
            'annual_result_id', v_row.id,
            'approval_id', v_approval.id,
            'fiscal_year', v_row.fiscal_year
        )
    );

    v_response := jsonb_build_object(
        'id', v_row.id,
        'status', v_row.status,
        'fiscal_year', v_row.fiscal_year,
        'audit_report_ref', v_row.audit_report_ref,
        'approval_id', v_approval.id,
        'replayed', false,
        'created_at', public.iso_utc(v_row.created_at)
    );
    perform public.idempotency_store(
        p_idempotency_key,
        'record_annual_results',
        v_response
    );
    return v_response;
end;
$$;

commit;

-- PART 5: apply the audited share value exactly.
begin;

create or replace function public.apply_annual_valuation_adjustment(
    p_actor uuid,
    p_annual_result_id uuid,
    p_target_value numeric,
    p_reason text
)
returns public.share_state
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_state public.share_state;
    v_before jsonb;
    v_delta numeric(18, 2);
begin
    select * into v_state
    from public.share_state as s
    where s.id = 1
    for update;

    if not found then
        raise exception 'validation_failed: share state is not initialized';
    end if;

    v_delta := public.round_half_up(
        (p_target_value - v_state.current_share_value)
            * v_state.sold_shares,
        2
    );
    if v_delta = 0 then
        return v_state;
    end if;

    v_before := to_jsonb(v_state);
    update public.share_state
    set net_other_assets = net_other_assets + v_delta
    where id = 1;

    v_state := public.apply_state_change(
        p_actor,
        'valuation.auto_applied',
        'annual_results',
        p_annual_result_id::text,
        v_before,
        jsonb_build_object(
            'delta', public.format_money(v_delta),
            'current_share_value', public.format_money(p_target_value)
        ),
        null,
        'valuation.auto_applied',
        jsonb_build_object(
            'annual_result_id', p_annual_result_id,
            'delta', public.format_money(v_delta),
            'current_share_value', public.format_money(p_target_value),
            'reason', p_reason,
            'changed_at', public.iso_utc(clock_timestamp())
        )
    );
    return v_state;
end;
$$;

revoke all on function public.apply_annual_valuation_adjustment(
    uuid, uuid, numeric, text
) from public, anon, authenticated;

commit;

-- PART 6: finalize valuation and notify on skipped prices.
begin;

create or replace function public.notify_valuation_skipped(
    p_annual_result_id uuid,
    p_fiscal_year integer,
    p_vps numeric,
    p_basis text
)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_count integer := 0;
    v_officer record;
    v_value text := coalesce(public.format_money(p_vps), 'not computable');
begin
    for v_officer in
        select distinct sr.user_id
        from public.staff_roles as sr
        where sr.role in ('board_chair', 'admin')
    loop
        perform public.notify_user(
            v_officer.user_id,
            'valuation.skipped',
            'Audited VPS not applied',
            format(
                'Fiscal year %s was approved, but VPS is %s. The current share value was not changed.',
                p_fiscal_year,
                v_value
            ),
            jsonb_build_object(
                'annual_result_id', p_annual_result_id,
                'fiscal_year', p_fiscal_year,
                'vps', v_value,
                'share_basis', p_basis
            )
        );
        v_count := v_count + 1;
    end loop;
    return v_count;
end;
$$;

create or replace function public.finalize_annual_valuation(
    p_actor uuid,
    p_row public.annual_results
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_net_assets numeric(18, 2);
    v_basis text := public.valuation_share_basis();
    v_shares bigint;
    v_vps numeric(18, 2);
    v_state public.share_state;
    v_notified integer := 0;
begin
    v_shares := case v_basis
        when 'sold' then p_row.sold_shares_at_year_end
        else p_row.total_shares_at_year_end
    end;
    v_net_assets := round(
        p_row.total_assets - p_row.total_liabilities,
        2
    );
    if v_shares > 0 then
        v_vps := public.round_half_up(v_net_assets / v_shares, 2);
    end if;

    if v_vps is null or v_vps <= 0 then
        v_notified := public.notify_valuation_skipped(
            p_row.id,
            p_row.fiscal_year,
            v_vps,
            v_basis
        );
        perform public.write_audit(
            p_actor,
            'annual_results.valuation_skipped',
            'annual_results',
            p_row.id::text,
            null,
            jsonb_build_object('vps', v_vps, 'share_basis', v_basis),
            null
        );
        perform public.write_outbox(
            'valuation.skipped',
            jsonb_build_object(
                'annual_result_id', p_row.id,
                'fiscal_year', p_row.fiscal_year,
                'vps', public.format_money(v_vps),
                'share_basis', v_basis,
                'reason', 'VPS must be positive before the share value can change'
            )
        );
        select * into v_state
        from public.share_state as s
        where s.id = 1;
    else
        v_state := public.apply_annual_valuation_adjustment(
            p_actor,
            p_row.id,
            v_vps,
            'Audited VPS for fiscal year ' || p_row.fiscal_year
        );
    end if;

    return jsonb_build_object(
        'net_assets', public.format_money(v_net_assets),
        'vps', public.format_money(v_vps),
        'share_basis', v_basis,
        'valuation_applied', coalesce(
            v_vps > 0 and v_state.current_share_value = v_vps,
            false
        ),
        'current_share_value', public.format_money(v_state.current_share_value),
        'offer_price', public.format_money(v_state.offer_price),
        'notified', v_notified
    );
end;
$$;

revoke all on function public.notify_valuation_skipped(
    uuid, integer, numeric, text
) from public, anon, authenticated;
revoke all on function public.finalize_annual_valuation(
    uuid, public.annual_results
) from public, anon, authenticated;

commit;

-- PART 7: maker-checker approval and automatic price flow.
begin;

create or replace function public.approve_annual_results(
    p_annual_results_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['board_chair', 'control_committee']::public.app_role[]
    );
    v_row public.annual_results;
    v_before jsonb;
    v_approval public.approvals;
    v_valuation jsonb;
begin
    select * into v_row
    from public.annual_results as a
    where a.id = p_annual_results_id
    for update;

    if not found then
        raise exception 'validation_failed: annual results not found';
    end if;
    if v_row.status = 'approved' then
        return jsonb_build_object(
            'id', v_row.id,
            'status', v_row.status,
            'fiscal_year', v_row.fiscal_year,
            'approved_by', v_row.approved_by,
            'replayed', true,
            'as_of', public.iso_utc(v_row.approved_at)
        );
    end if;
    if v_row.status not in ('draft', 'pending_approval') then
        raise exception 'validation_failed: annual results are %', v_row.status;
    end if;
    if v_row.created_by = v_uid then
        raise exception 'approval_required: a different approver is required';
    end if;

    select * into v_approval
    from public.approvals as a
    where a.kind = 'annual_results'
      and a.status = 'pending'
      and a.payload ->> 'annual_result_id' = p_annual_results_id::text
    order by a.created_at desc
    limit 1
    for update;

    if not found then
        raise exception 'approval_required: no pending approval for annual results';
    end if;
    if v_approval.requested_by = v_uid then
        raise exception 'approval_required: a different approver is required';
    end if;

    v_before := to_jsonb(v_row);
    update public.annual_results
    set
        status = 'approved',
        approved_by = v_uid,
        approved_at = clock_timestamp()
    where id = v_row.id
    returning * into v_row;

    update public.approvals
    set
        status = 'approved',
        approved_by = v_uid,
        decided_at = clock_timestamp()
    where id = v_approval.id;

    perform public.write_audit(
        v_uid,
        'annual_results.approved',
        'annual_results',
        v_row.id::text,
        v_before,
        to_jsonb(v_row),
        v_approval.id
    );
    perform public.write_outbox(
        'annual_results.approved',
        jsonb_build_object(
            'annual_result_id', v_row.id,
            'approval_id', v_approval.id,
            'fiscal_year', v_row.fiscal_year,
            'approved_at', public.iso_utc(v_row.approved_at)
        )
    );

    v_valuation := public.finalize_annual_valuation(v_uid, v_row);

    return v_valuation || jsonb_build_object(
        'id', v_row.id,
        'status', v_row.status,
        'fiscal_year', v_row.fiscal_year,
        'approved_by', v_row.approved_by,
        'replayed', false,
        'as_of', public.iso_utc(v_row.approved_at)
    );
end;
$$;

commit;

-- PART 8: audited valuation metrics for verified members.
begin;

create or replace function public.get_valuation_metrics()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_row public.annual_results;
    v_net_assets numeric(18, 2);
    v_basis text;
    v_shares bigint;
begin
    perform public.require_verified();
    v_basis := public.valuation_share_basis();

    select * into v_row
    from public.annual_results as a
    where a.status = 'approved'
    order by a.fiscal_year desc
    limit 1;

    if not found then
        return null;
    end if;

    v_net_assets := round(
        v_row.total_assets - v_row.total_liabilities,
        2
    );
    v_shares := case v_basis
        when 'sold' then v_row.sold_shares_at_year_end
        else v_row.total_shares_at_year_end
    end;

    return jsonb_build_object(
        'eps', case
            when v_shares = 0 then null
            else public.format_money(public.round_half_up(
                v_row.audited_net_profit / v_shares,
                2
            ))
        end,
        'vps', case
            when v_shares = 0 then null
            else public.format_money(public.round_half_up(
                v_net_assets / v_shares,
                2
            ))
        end,
        'net_assets', public.format_money(v_net_assets),
        'fiscal_year', v_row.fiscal_year,
        'fiscal_year_end_date', v_row.fiscal_year_end_date,
        'share_basis', v_basis,
        'as_of', public.iso_utc(v_row.approved_at),
        'source', 'audited'
    );
end;
$$;

create or replace function public.list_annual_results()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(
        array[
            'treasurer',
            'admin',
            'board_chair',
            'control_committee'
        ]::public.app_role[]
    );
    return coalesce((
        select jsonb_agg(
            jsonb_build_object(
                'id', a.id,
                'fiscal_year', a.fiscal_year,
                'fiscal_year_end_date', a.fiscal_year_end_date,
                'audited_net_profit', public.format_money(
                    a.audited_net_profit
                ),
                'total_assets', public.format_money(a.total_assets),
                'total_liabilities', public.format_money(
                    a.total_liabilities
                ),
                'member_savings', public.format_money(a.member_savings),
                'total_shares_at_year_end', a.total_shares_at_year_end,
                'sold_shares_at_year_end', a.sold_shares_at_year_end,
                'audit_report_ref', a.audit_report_ref,
                'status', a.status,
                'share_basis', public.valuation_share_basis(),
                'created_by', a.created_by,
                'approved_by', a.approved_by,
                'approved_at', case
                    when a.approved_at is null then null
                    else public.iso_utc(a.approved_at)
                end,
                'approval_id', ap.id,
                'approval_status', ap.status,
                'approval_requested_by', ap.requested_by,
                'created_at', public.iso_utc(a.created_at)
            )
            order by a.fiscal_year desc
        )
        from public.annual_results as a
        left join lateral (
            select
                ap_inner.id,
                ap_inner.status,
                ap_inner.requested_by
            from public.approvals as ap_inner
            where ap_inner.kind = 'annual_results'
              and ap_inner.payload ->> 'annual_result_id' = a.id::text
            order by ap_inner.created_at desc
            limit 1
        ) as ap on true
    ), '[]'::jsonb);
end;
$$;

commit;

-- PART 9: smoke-check coverage and RPC grants.
begin;

create or replace function public.smoke_check()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_failures jsonb;
begin
    select coalesce(
        jsonb_agg(f order by f ->> 'check_code'),
        '[]'::jsonb
    )
    into v_failures
    from (
        select jsonb_build_object(
            'check_code', c.check_code,
            'expected', c.expected,
            'actual', c.actual
        ) as f
        from public.check_balances_internal() as c
        union all
        select jsonb_build_object(
            'check_code', p.problem,
            'expected', 'no problem',
            'actual', coalesce(p.detail, '')
        ) as f
        from public.check_pool_balances_internal() as p
        union all
        select jsonb_build_object(
            'check_code', 'annual_results_approval_inconsistent',
            'expected', 'approved rows have a different approver',
            'actual', a.id::text
        ) as f
        from public.annual_results as a
        where a.status = 'approved'
          and (
              a.approved_by is null
              or a.approved_at is null
              or a.approved_by = a.created_by
          )
        union all
        select jsonb_build_object(
            'check_code', 'valuation_share_basis_invalid',
            'expected', 'authorized or sold',
            'actual', public.setting_text(
                'valuation_share_basis',
                'authorized'
            )
        ) as f
        where public.setting_text('valuation_share_basis', 'authorized')
            not in ('authorized', 'sold')
        union all
        select jsonb_build_object(
            'check_code', 'valuation_rpc_missing',
            'expected', 'all audited valuation RPCs installed',
            'actual', string_agg(v.name, ',')
        ) as f
        from (
            values
                ('record_annual_results'),
                ('approve_annual_results'),
                ('get_valuation_metrics'),
                ('list_annual_results')
        ) as v(name)
        where not exists (
            select 1
            from pg_proc as p
            join pg_namespace as n on n.oid = p.pronamespace
            where n.nspname = 'public'
              and p.proname = v.name
        )
        having count(*) > 0
    ) as checks;

    return jsonb_build_object(
        'healthy', jsonb_array_length(v_failures) = 0,
        'failures', v_failures
    );
end;
$$;

do $$
declare
    r record;
begin
    for r in
        select p.oid::regprocedure as sig
        from pg_proc as p
        join pg_namespace as n on n.oid = p.pronamespace
        where n.nspname = 'public'
          and p.proname = any (array[
              'record_annual_results',
              'approve_annual_results',
              'get_valuation_metrics',
              'list_annual_results'
          ])
    loop
        execute format(
            'revoke all on function %s from public, anon, authenticated',
            r.sig
        );
        execute format(
            'grant execute on function %s to authenticated, service_role',
            r.sig
        );
    end loop;
end
$$;

revoke all on function public.smoke_check()
    from public, anon, authenticated;
grant execute on function public.smoke_check() to service_role;

commit;
