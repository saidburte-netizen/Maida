-- Maida SACCO: require an approved identity document before verification.
-- Forward-only and additive. Does not edit an applied migration.

begin;

insert into public.app_settings (key, value, description)
values (
    'kyc_required_types',
    '["national_id","kebele_id","passport"]'::jsonb,
    'Approved identity types accepted for member verification'
)
on conflict (key) do nothing;

create or replace function public.kyc_required_types()
returns text[]
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select coalesce(
        array_agg(distinct t order by t),
        array['national_id', 'kebele_id', 'passport']::text[]
    )
    from jsonb_array_elements_text(
        coalesce(
            (
                select s.value
                from public.app_settings as s
                where s.key = 'kyc_required_types'
            ),
            '[]'::jsonb
        )
    ) as t;
$$;

create or replace function public.review_member(
    p_member_id uuid,
    p_decision text,
    p_note text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_staff(
        array['secretary', 'admin']::public.app_role[]
    );
    v_member public.members;
    v_before jsonb;
    v_status public.member_status;
    v_event_type text;
    v_response jsonb;
    v_required_types text[] := public.kyc_required_types();
begin
    if p_decision not in ('verified', 'rejected', 'suspended') then
        raise exception 'validation_failed: decision must be verified, rejected or suspended';
    end if;
    if p_member_id = v_uid then
        raise exception 'forbidden: a staff member cannot review themselves';
    end if;

    v_status := p_decision::public.member_status;

    if v_status = 'suspended' and not public.has_role('admin'::public.app_role) then
        raise exception 'forbidden: only admin can suspend a member';
    end if;

    select * into v_member
    from public.members as m
    where m.id = p_member_id
    for update;

    if not found then
        raise exception 'validation_failed: member not found';
    end if;
    if v_member.status = 'draft' then
        raise exception 'validation_failed: member has not completed registration';
    end if;
    if v_status = 'verified' and v_member.status = 'verified' then
        return jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'reviewed_at', public.iso_utc(v_member.reviewed_at)
        );
    end if;

    if v_status = 'verified' and not exists (
        select 1
        from public.kyc_documents as d
        where d.member_id = p_member_id
          and d.status = 'approved'
          and d.doc_type = any (v_required_types)
    ) then
        raise exception 'validation_failed: an approved identity document is required';
    end if;

    v_before := to_jsonb(v_member);

    update public.members
    set
        status = v_status,
        reviewed_by = v_uid,
        reviewed_at = clock_timestamp(),
        review_note = p_note
    where id = p_member_id
    returning * into v_member;

    v_event_type := case
        when v_status = 'verified' then 'member.verified'
        else 'member.rejected'
    end;

    perform public.write_audit(
        v_uid,
        'member.' || v_status::text,
        'members',
        v_member.id::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    perform public.write_outbox(
        v_event_type,
        jsonb_build_object(
            'member_id', v_member.id,
            'member_no', v_member.member_no,
            'status', v_member.status,
            'note', p_note,
            'reviewed_at', public.iso_utc(v_member.reviewed_at)
        )
    );

    v_response := jsonb_build_object(
        'member_id', v_member.id,
        'member_no', v_member.member_no,
        'status', v_member.status,
        'reviewed_at', public.iso_utc(v_member.reviewed_at)
    );
    return v_response;
end;
$$;

revoke all on function public.kyc_required_types() from public, anon;
grant execute on function public.review_member(uuid, text, text)
    to authenticated, service_role;

commit;
