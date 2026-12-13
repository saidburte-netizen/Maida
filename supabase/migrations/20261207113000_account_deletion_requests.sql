-- Account deletion request queue. Financial and audit history remains
-- append-only; staff records the request lifecycle while applying retention
-- and identity-removal policy outside this client-facing RPC.
-- Rollback plan: drop the new RPCs, then the request table and its index.

begin;

create table if not exists public.account_deletion_requests (
    id uuid primary key default gen_random_uuid(),
    member_id uuid references public.members (id) on delete set null,
    status text not null default 'pending'
        check (status in ('pending', 'processing', 'completed', 'rejected')),
    requested_at timestamptz not null default now(),
    handled_by uuid references auth.users (id) on delete set null,
    handled_at timestamptz
);

create unique index if not exists account_deletion_one_open_request_idx
    on public.account_deletion_requests (member_id)
    where member_id is not null and status in ('pending', 'processing');
create index if not exists account_deletion_requests_queue_idx
    on public.account_deletion_requests (status, requested_at);

alter table public.account_deletion_requests enable row level security;
revoke all on public.account_deletion_requests from public, anon, authenticated;
grant all on public.account_deletion_requests to service_role;

create or replace function public.request_account_deletion()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_member_no text;
    v_request public.account_deletion_requests;
    v_created boolean;
begin
    select m.member_no into v_member_no
    from public.members as m
    where m.id = v_uid;

    if v_member_no is null then
        raise exception 'validation_failed: member profile not found';
    end if;

    insert into public.account_deletion_requests (member_id)
    values (v_uid)
    on conflict do nothing
    returning * into v_request;
    v_created := found;

    if not v_created then
        select * into v_request
        from public.account_deletion_requests as r
        where r.member_id = v_uid
          and r.status in ('pending', 'processing')
        order by r.requested_at desc
        limit 1
        for update;
    end if;

    if v_request.id is null then
        raise exception 'server_error: deletion request could not be recorded';
    end if;

    if v_created then
        perform public.write_audit(
            v_uid,
            'account_deletion.requested',
            'account_deletion_requests',
            v_request.id::text,
            null,
            jsonb_build_object('status', v_request.status),
            null
        );
    end if;

    return jsonb_build_object(
        'id', v_request.id,
        'member_no', v_member_no,
        'status', v_request.status,
        'requested_at', public.iso_utc(v_request.requested_at),
        'handled_at', case
            when v_request.handled_at is null then null
            else public.iso_utc(v_request.handled_at)
        end
    );
end;
$$;

create or replace function public.update_my_profile(
    p_full_name text,
    p_email text default null,
    p_town text default null,
    p_occupation text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_member public.members;
    v_before jsonb;
begin
    select * into v_member
    from public.members as m
    where m.id = v_uid
    for update;

    if not found then
        raise exception 'forbidden: member profile not found';
    end if;
    if nullif(btrim(p_full_name), '') is null or length(btrim(p_full_name)) < 3 then
        raise exception 'validation_failed: full name is required';
    end if;
    if nullif(btrim(p_email), '') is null
       or p_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
        raise exception 'validation_failed: a valid email is required';
    end if;
    if nullif(btrim(p_town), '') is null then
        raise exception 'validation_failed: town is required';
    end if;
    if nullif(btrim(p_occupation), '') is null then
        raise exception 'validation_failed: occupation is required';
    end if;

    v_before := to_jsonb(v_member);
    update public.members
    set full_name = btrim(p_full_name),
        email = lower(btrim(p_email)),
        town = btrim(p_town),
        occupation = btrim(p_occupation)
    where id = v_uid
    returning * into v_member;

    perform public.write_audit(
        v_uid,
        'member.profile_updated',
        'members',
        v_uid::text,
        v_before,
        to_jsonb(v_member),
        null
    );

    return public.get_my_profile();
end;
$$;

create or replace function public.list_my_account_deletion_requests()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_uid uuid := public.require_auth();
    v_items jsonb;
begin
    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', r.id,
                'member_no', m.member_no,
                'status', r.status,
                'requested_at', public.iso_utc(r.requested_at),
                'handled_at', case
                    when r.handled_at is null then null
                    else public.iso_utc(r.handled_at)
                end
            )
            order by r.requested_at desc
        ),
        '[]'::jsonb
    )
    into v_items
    from public.account_deletion_requests as r
    left join public.members as m on m.id = r.member_id
    where r.member_id = v_uid;

    return jsonb_build_object('items', v_items);
end;
$$;

create or replace function public.list_account_deletion_requests()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_items jsonb;
begin
    perform public.require_staff(
        array['secretary', 'admin']::public.app_role[]
    );

    select coalesce(
        jsonb_agg(
            jsonb_build_object(
                'id', r.id,
                'member_no', m.member_no,
                'status', r.status,
                'requested_at', public.iso_utc(r.requested_at),
                'handled_at', case
                    when r.handled_at is null then null
                    else public.iso_utc(r.handled_at)
                end
            )
            order by r.requested_at asc
        ),
        '[]'::jsonb
    )
    into v_items
    from public.account_deletion_requests as r
    left join public.members as m on m.id = r.member_id
    where r.status in ('pending', 'processing');

    return jsonb_build_object('items', v_items);
end;
$$;

create or replace function public.review_account_deletion_request(
    p_request_id uuid,
    p_decision text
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
    v_request public.account_deletion_requests;
    v_before jsonb;
begin
    if p_decision not in ('processing', 'completed', 'rejected') then
        raise exception 'validation_failed: unsupported deletion request decision';
    end if;

    select * into v_request
    from public.account_deletion_requests as r
    where r.id = p_request_id
    for update;

    if not found then
        raise exception 'validation_failed: deletion request not found';
    end if;
    if v_request.member_id = v_uid then
        raise exception 'forbidden: a member cannot review their own deletion request';
    end if;
    if not (
        (v_request.status = 'pending' and p_decision in ('processing', 'rejected'))
        or (v_request.status = 'processing' and p_decision = 'completed')
    ) then
        raise exception 'conflict: deletion request status cannot transition to %', p_decision;
    end if;

    v_before := jsonb_build_object('status', v_request.status);
    update public.account_deletion_requests
    set status = p_decision,
        handled_by = v_uid,
        handled_at = clock_timestamp()
    where id = p_request_id
    returning * into v_request;

    perform public.write_audit(
        v_uid,
        'account_deletion.' || p_decision,
        'account_deletion_requests',
        v_request.id::text,
        v_before,
        jsonb_build_object('status', v_request.status),
        null
    );

    return jsonb_build_object(
        'id', v_request.id,
        'status', v_request.status,
        'requested_at', public.iso_utc(v_request.requested_at),
        'handled_at', public.iso_utc(v_request.handled_at)
    );
end;
$$;

revoke all on function public.request_account_deletion() from public, anon, authenticated;
revoke all on function public.update_my_profile(text, text, text, text)
    from public, anon, authenticated;
revoke all on function public.list_my_account_deletion_requests() from public, anon, authenticated;
revoke all on function public.list_account_deletion_requests() from public, anon, authenticated;
revoke all on function public.review_account_deletion_request(uuid, text)
    from public, anon, authenticated;
grant execute on function public.request_account_deletion() to authenticated, service_role;
grant execute on function public.update_my_profile(text, text, text, text)
    to authenticated, service_role;
grant execute on function public.list_my_account_deletion_requests() to authenticated, service_role;
grant execute on function public.list_account_deletion_requests() to authenticated, service_role;
grant execute on function public.review_account_deletion_request(uuid, text)
    to authenticated, service_role;

commit;
