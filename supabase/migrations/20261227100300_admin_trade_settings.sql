-- Extends the audited admin setting allow-list with share-trade controls.
-- Forward-only; preserves all existing setting behaviour.

begin;

create or replace function public.get_admin_settings()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
    perform public.require_staff(array['admin']::public.app_role[]);
    return coalesce((
        select jsonb_agg(
            jsonb_build_object(
                'key', s.key,
                'value', s.value,
                'description', s.description,
                'updated_at', public.iso_utc(s.updated_at)
            )
            order by s.key
        )
        from public.app_settings as s
        where s.key in (
            'approval_threshold_etb',
            'id_rejection_retention_days',
            'kyc_required_types',
            'price_update_hours',
            'share_public_name',
            'share_market_open',
            'share_approval_limit_etb',
            'share_message_rate_limit'
        )
    ), '[]'::jsonb);
end;
$$;

create or replace function public.update_setting(
    p_key text,
    p_value jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(array['admin']::public.app_role[]);
    v_before public.app_settings;
    v_after public.app_settings;
    v_text text;
    v_amount numeric;
    v_days integer;
    v_types text[];
    v_bool boolean;
    v_value jsonb;
begin
    if p_key not in (
        'approval_threshold_etb',
        'id_rejection_retention_days',
        'kyc_required_types',
        'price_update_hours',
        'share_public_name',
        'share_market_open',
        'share_approval_limit_etb',
        'share_message_rate_limit'
    ) then
        raise exception 'forbidden: setting is not editable';
    end if;
    if p_value is null then
        raise exception 'validation_failed: value is required';
    end if;

    if p_key in ('approval_threshold_etb', 'share_approval_limit_etb') then
        v_text := p_value #>> '{}';
        if v_text is null or v_text !~ '^-?\d+(\.\d{1,2})?$' then
            raise exception 'validation_failed: approval threshold must be a number with at most 2 decimals';
        end if;
        v_amount := v_text::numeric;
        if v_amount < 0 or v_amount > 1000000000000 then
            raise exception 'validation_failed: approval threshold is out of range';
        end if;
        v_value := to_jsonb(round(v_amount, 2));
    elsif p_key = 'price_update_hours' then
        v_text := p_value #>> '{}';
        if v_text is null or v_text !~ '^\d+$' then
            raise exception 'validation_failed: price update hours must be a whole number (0 means live)';
        end if;
        v_days := v_text::integer;
        if v_days < 0 or v_days > 168 then
            raise exception 'validation_failed: price update hours must be between 0 and 168';
        end if;
        v_value := to_jsonb(v_days);
    elsif p_key = 'id_rejection_retention_days' then
        v_text := p_value #>> '{}';
        if v_text is null or v_text !~ '^\d+$' then
            raise exception 'validation_failed: retention days must be a whole number';
        end if;
        v_days := v_text::integer;
        if v_days < 1 or v_days > 3650 then
            raise exception 'validation_failed: retention days must be between 1 and 3650';
        end if;
        v_value := to_jsonb(v_days);
    elsif p_key = 'share_market_open' then
        if jsonb_typeof(p_value) = 'boolean' then
            v_bool := (p_value #>> '{}')::boolean;
        elsif p_value #>> '{}' in ('true', 'false') then
            v_bool := (p_value #>> '{}')::boolean;
        else
            raise exception 'validation_failed: market switch must be true or false';
        end if;
        v_value := to_jsonb(v_bool);
    elsif p_key = 'share_message_rate_limit' then
        v_text := p_value #>> '{}';
        if v_text is null or v_text !~ '^\d+$' then
            raise exception 'validation_failed: message rate limit must be a whole number';
        end if;
        v_days := v_text::integer;
        if v_days < 1 or v_days > 200 then
            raise exception 'validation_failed: message rate limit must be between 1 and 200';
        end if;
        v_value := to_jsonb(v_days);
    elsif p_key = 'share_public_name' then
        if jsonb_typeof(p_value) <> 'string' then
            raise exception 'validation_failed: public share name must be text';
        end if;
        v_text := btrim(p_value #>> '{}');
        if length(v_text) < 1 or length(v_text) > 80 then
            raise exception 'validation_failed: public share name must be 1 to 80 characters';
        end if;
        v_value := to_jsonb(v_text);
    else
        if jsonb_typeof(p_value) <> 'array' then
            raise exception 'validation_failed: required KYC types must be an array';
        end if;
        select array_agg(distinct t order by t)
        into v_types
        from jsonb_array_elements_text(p_value) as t;
        if coalesce(cardinality(v_types), 0) = 0 then
            raise exception 'validation_failed: at least one required KYC type is needed';
        end if;
        if exists (
            select 1
            from unnest(v_types) as t
            where t not in ('national_id', 'kebele_id', 'passport')
        ) then
            raise exception 'validation_failed: unsupported required KYC type';
        end if;
        v_value := to_jsonb(v_types);
    end if;

    select * into v_before
    from public.app_settings as s
    where s.key = p_key
    for update;
    if not found then
        raise exception 'validation_failed: setting not found';
    end if;
    if v_before.value = v_value then
        return jsonb_build_object(
            'key', v_before.key,
            'value', v_before.value,
            'updated_at', public.iso_utc(v_before.updated_at),
            'changed', false
        );
    end if;

    update public.app_settings
    set value = v_value
    where key = p_key
    returning * into v_after;

    perform public.write_audit(
        v_uid,
        'setting.updated',
        'app_settings',
        p_key,
        jsonb_build_object('value', v_before.value),
        jsonb_build_object('value', v_after.value),
        null
    );

    return jsonb_build_object(
        'key', v_after.key,
        'value', v_after.value,
        'updated_at', public.iso_utc(v_after.updated_at),
        'changed', true
    );
end;
$$;

revoke all on function public.get_admin_settings() from public, anon;
revoke all on function public.update_setting(text, jsonb) from public, anon;
grant execute on function public.get_admin_settings() to authenticated, service_role;
grant execute on function public.update_setting(text, jsonb)
    to authenticated, service_role;

commit;
