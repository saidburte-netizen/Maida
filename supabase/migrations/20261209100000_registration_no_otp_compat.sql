-- Registration no-OTP compat: allow complete_registration to set phone (email-signup flow).
-- Forward-only, additive. No begin/commit.

-- Drop the old 6-arg overload so 6-arg calls resolve unambiguously to the
-- 7-arg version below (p_phone defaults to null).
drop function if exists public.complete_registration(
    text, text, text, text, text, text
);

create or replace function public.complete_registration(
    p_full_name text,
    p_email text,
    p_town text,
    p_occupation text,
    p_referrer_member_no text,
    p_id_photo_path text,
    p_phone text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_member public.members;
    v_referrer public.members;
    v_before jsonb;
    v_phone text := nullif(btrim(p_phone), '');
begin
    select * into v_member
    from public.members as m
    where m.id = v_uid
    for update;

    if not found then
        raise exception 'forbidden: member profile not found';
    end if;

    if v_member.status not in ('draft', 'rejected', 'needs_changes') then
        raise exception 'validation_failed: registration cannot be submitted in status %', v_member.status;
    end if;

    if nullif(btrim(p_full_name), '') is null or length(btrim(p_full_name)) < 3 then
        raise exception 'validation_failed: full name is required';
    end if;

    v_phone := coalesce(v_phone, v_member.phone);
    if v_phone is null or v_phone !~ '^\+?[0-9]{9,15}$' then
        raise exception 'validation_failed: a valid phone number is required';
    end if;

    if nullif(btrim(p_email), '') is null or p_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
        raise exception 'validation_failed: a valid email is required';
    end if;
    if nullif(btrim(p_town), '') is null then
        raise exception 'validation_failed: town is required';
    end if;
    if nullif(btrim(p_occupation), '') is null then
        raise exception 'validation_failed: occupation is required';
    end if;
    if nullif(btrim(p_id_photo_path), '') is null then
        raise exception 'validation_failed: id photo is required';
    end if;
    if p_id_photo_path not like v_uid::text || '/%' then
        raise exception 'validation_failed: id photo must be stored under the member folder';
    end if;

    if nullif(btrim(p_referrer_member_no), '') is not null then
        select * into v_referrer
        from public.members as m
        where m.member_no = btrim(p_referrer_member_no);

        if not found then
            raise exception 'validation_failed: referrer member number not found';
        end if;
        if v_referrer.id = v_uid then
            raise exception 'validation_failed: a member cannot refer themselves';
        end if;
        if v_referrer.status <> 'verified' then
            raise exception 'validation_failed: referrer must be a verified member';
        end if;
    end if;

    v_before := to_jsonb(v_member);

    update public.members
    set
        full_name = btrim(p_full_name),
        email = lower(btrim(p_email)),
        phone = v_phone,
        town = btrim(p_town),
        occupation = btrim(p_occupation),
        referrer_member_id = v_referrer.id,
        id_photo_path = p_id_photo_path,
        status = 'pending_review'
    where id = v_uid
    returning * into v_member;

    perform public.write_audit(
        v_uid,
        'member.registration_completed',
        'members',
        v_uid::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    perform public.write_outbox(
        'member.registered',
        jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'registered_at', public.iso_utc(v_member.updated_at)
        )
    );

    return public.get_my_profile();
end;
$$;

revoke all on function public.complete_registration(text, text, text, text, text, text, text) from public, anon;
grant execute on function public.complete_registration(text, text, text, text, text, text, text) to authenticated, service_role;
