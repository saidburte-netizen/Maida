-- Maida SACCO: shared helper functions. These are internal building blocks;
-- execute is revoked from API roles at the end of this migration.
-- Rollback plan: docs/ROLLBACK.md#20261202090400.

begin;

create or replace function public.format_money(p_amount numeric)
returns text
language sql
immutable
as $$
    select to_char(coalesce(p_amount, 0), 'FM9999999999999990.00');
$$;

create or replace function public.iso_utc(p_value timestamptz)
returns text
language sql
immutable
as $$
    select to_char(
        coalesce(p_value, now()) at time zone 'UTC',
        'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
    );
$$;

create or replace function public.compute_share_value(
    p_pooled_cash numeric,
    p_net_other_assets numeric,
    p_sold_shares bigint,
    p_offer_price numeric
)
returns numeric
language sql
immutable
as $$
    select case
        when p_sold_shares = 0 then round(p_offer_price, 2)
        else round((p_pooled_cash + p_net_other_assets) / p_sold_shares, 2)
    end;
$$;

create or replace function public.setting_text(p_key text, p_default text default null)
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select coalesce(
        (select s.value #>> '{}' from public.app_settings as s where s.key = p_key),
        p_default
    );
$$;

create or replace function public.setting_numeric(p_key text, p_default numeric default null)
returns numeric
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select coalesce(
        (select (s.value #>> '{}')::numeric from public.app_settings as s where s.key = p_key),
        p_default
    );
$$;

create or replace function public.setting_boolean(p_key text, p_default boolean default false)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select coalesce(
        (select (s.value #>> '{}')::boolean from public.app_settings as s where s.key = p_key),
        p_default
    );
$$;

create or replace function public.has_role(p_role public.app_role)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        where sr.user_id = auth.uid()
          and sr.role = p_role
    );
$$;

create or replace function public.has_any_role(p_roles public.app_role[])
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        where sr.user_id = auth.uid()
          and sr.role = any (p_roles)
    );
$$;

create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.staff_roles as sr
        where sr.user_id = auth.uid()
    );
$$;

create or replace function public.require_auth()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := auth.uid();
begin
    if v_uid is null then
        raise exception 'forbidden: authentication required';
    end if;
    return v_uid;
end;
$$;

create or replace function public.require_verified()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_status public.member_status;
begin
    if public.has_role('control_committee'::public.app_role) then
        raise exception 'forbidden: control committee is read-only';
    end if;

    select m.status into v_status
    from public.members as m
    where m.id = v_uid;

    if v_status is distinct from 'verified' then
        raise exception 'not_verified: member is not verified';
    end if;

    return v_uid;
end;
$$;

create or replace function public.require_staff(p_roles public.app_role[])
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.has_any_role(p_roles) then
        raise exception 'forbidden: one of % is required', array_to_string(p_roles, ', ');
    end if;
    return v_uid;
end;
$$;

-- Share aggregates are visible to verified members and all staff roles. The
-- anonymous role has no access: clients must complete phone OTP and ID review
-- before they can read share data.
create or replace function public.require_state_reader()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_status public.member_status;
begin
    if public.has_any_role(
        array[
            'secretary', 'treasurer', 'board_chair', 'control_committee', 'admin'
        ]::public.app_role[]
    ) then
        return v_uid;
    end if;

    select m.status into v_status
    from public.members as m
    where m.id = v_uid;

    if v_status = 'verified' then
        return v_uid;
    end if;

    raise exception 'forbidden: verified member or staff role required';
end;
$$;

-- Balance checks are restricted to the roles that own financial oversight.
create or replace function public.require_balance_reader()
returns uuid
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
begin
    if not public.has_any_role(
        array[
            'control_committee', 'treasurer', 'board_chair', 'admin'
        ]::public.app_role[]
    ) then
        raise exception 'forbidden: balance check requires control_committee, treasurer, board_chair or admin';
    end if;

    return v_uid;
end;
$$;

-- Idempotency is global per key, not per RPC. A key is bound to its first
-- operation and actor; replaying it from another operation/actor is rejected.
create or replace function public.idempotency_lookup(p_key uuid, p_operation text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_row public.idempotency_keys;
    v_uid uuid := auth.uid();
begin
    if p_key is null then
        raise exception 'validation_failed: idempotency key is required';
    end if;

    -- Serialises retries of the same key across concurrent sessions.
    perform pg_advisory_xact_lock(hashtextextended(p_key::text, 0));

    select * into v_row
    from public.idempotency_keys as k
    where k.key = p_key;

    if found then
        if v_row.operation <> p_operation then
            raise exception 'validation_failed: idempotency key already used for %', v_row.operation;
        end if;
        if v_row.actor is distinct from v_uid then
            raise exception 'forbidden: idempotency key belongs to another actor';
        end if;
        return v_row.response;
    end if;

    return null;
end;
$$;

-- Same as idempotency_lookup, but binds the key to an explicit member id. Used
-- by member self-service RPCs so the lookup is scoped to the caller's member.
create or replace function public.idempotency_lookup_for(
    p_key uuid,
    p_operation text,
    p_actor uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_row public.idempotency_keys;
begin
    if p_key is null then
        raise exception 'validation_failed: idempotency key is required';
    end if;

    perform pg_advisory_xact_lock(hashtextextended(p_key::text, 0));

    select * into v_row
    from public.idempotency_keys as k
    where k.key = p_key;

    if found then
        if v_row.operation <> p_operation then
            raise exception 'validation_failed: idempotency key already used for %', v_row.operation;
        end if;
        if v_row.actor is distinct from p_actor then
            raise exception 'forbidden: idempotency key belongs to another member';
        end if;
        return v_row.response;
    end if;

    return null;
end;
$$;

create or replace function public.idempotency_store(
    p_key uuid,
    p_operation text,
    p_response jsonb
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    insert into public.idempotency_keys (key, operation, actor, response)
    values (p_key, p_operation, auth.uid(), p_response)
    on conflict (key) do nothing;
end;
$$;

create or replace function public.write_audit(
    p_actor uuid,
    p_action text,
    p_entity text,
    p_entity_id text,
    p_before jsonb,
    p_after jsonb,
    p_request_id uuid
)
returns void
language sql
security definer
set search_path = public, pg_temp
as $$
    insert into public.audit_log (
        actor, action, entity, entity_id, before, after, request_id
    )
    values (
        p_actor, p_action, p_entity, p_entity_id, p_before, p_after, p_request_id
    );
$$;

create or replace function public.write_outbox(
    p_event_type text,
    p_payload jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_id uuid;
begin
    insert into public.outbox_events (event_type, payload)
    values (p_event_type, p_payload)
    returning id into v_id;

    return v_id;
end;
$$;

-- Called exactly once after a successful state mutation. It locks the state
-- singleton, increments the version, recomputes NAV, snapshots the row, audits
-- it and enqueues the outbox event. Ledger and holding writes happen in the
-- same caller transaction before this finalizer, so all-or-nothing is preserved.
create or replace function public.apply_state_change(
    p_actor uuid,
    p_action text,
    p_entity text,
    p_entity_id text,
    p_before jsonb,
    p_after jsonb,
    p_request_id uuid,
    p_event_type text,
    p_event_payload jsonb
)
returns public.share_state
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_state public.share_state;
begin
    select * into v_state
    from public.share_state
    where id = 1
    for update;

    if not found then
        raise exception 'validation_failed: share state is not initialized';
    end if;

    update public.share_state
    set
        version = version + 1,
        current_share_value = public.compute_share_value(
            pooled_cash,
            net_other_assets,
            sold_shares,
            offer_price
        ),
        updated_at = clock_timestamp()
    where id = 1
    returning * into v_state;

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
    values (
        v_state.version,
        v_state.updated_at,
        v_state.authorized_shares,
        v_state.sold_shares,
        v_state.authorized_shares - v_state.sold_shares,
        v_state.offer_price,
        v_state.sold_value,
        (v_state.authorized_shares - v_state.sold_shares) * v_state.offer_price,
        v_state.pooled_cash,
        v_state.net_other_assets,
        v_state.current_share_value,
        v_state.policy_code,
        v_state.policy_version
    );

    perform public.write_audit(
        p_actor,
        p_action,
        p_entity,
        p_entity_id,
        p_before,
        p_after,
        p_request_id
    );

    if p_event_type is not null then
        perform public.write_outbox(p_event_type, p_event_payload);
    end if;

    return v_state;
end;
$$;

-- Internal helpers are not part of the public RPC contract.
revoke all on function public.idempotency_lookup(uuid, text) from public;
revoke all on function public.idempotency_store(uuid, text, jsonb) from public;
revoke all on function public.write_audit(uuid, text, text, text, jsonb, jsonb, uuid) from public;
revoke all on function public.write_outbox(text, jsonb) from public;
revoke all on function public.apply_state_change(
    uuid, text, text, text, jsonb, jsonb, uuid, text, jsonb
) from public;

commit;
