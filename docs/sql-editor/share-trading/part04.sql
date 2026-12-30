-- Maida share trading deploy part 04
-- Source: supabase/migrations/20261227100100_share_trade_schema.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

-- Reviewer eligibility: admins and cashiers by role, or any active staff
-- member explicitly granted review access by an admin.
create or replace function public.is_share_trade_reviewer(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select public.is_active_staff(p_user_id)
        and (
            exists (
                select 1
                from public.staff_roles as sr
                where sr.user_id = p_user_id
                  and sr.role in ('admin'::public.app_role, 'cashier'::public.app_role)
            )
            or exists (
                select 1
                from public.share_trade_reviewers as r
                where r.user_id = p_user_id
            )
        );
$$;

create or replace function public.can_access_share_request(
    p_request_id uuid,
    p_user_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select exists (
        select 1
        from public.share_requests as r
        where r.id = p_request_id
          and (
              r.member_id = p_user_id
              or public.is_share_trade_reviewer(p_user_id)
              or (
                  r.assigned_to = p_user_id
                  and public.is_active_staff(p_user_id)
              )
          )
    );
$$;

create or replace function public.share_request_id_from_path(p_name text)
returns uuid
language plpgsql
immutable
security definer
set search_path = public, storage, pg_temp
as $$
declare
    v_first text;
begin
    if p_name is null then
        return null;
    end if;
    v_first := (storage.foldername(p_name))[1];
    if v_first is null
        or v_first !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    then
        return null;
    end if;
    return v_first::uuid;
exception
    when others then
        return null;
end;
$$;

alter table public.share_trade_reviewers enable row level security;

alter table public.share_request_messages enable row level security;

revoke all on public.share_trade_reviewers, public.share_request_messages
    from anon, authenticated;

grant select on public.share_trade_reviewers, public.share_request_messages
    to authenticated;

grant all on public.share_trade_reviewers, public.share_request_messages
    to service_role;

drop policy if exists share_trade_reviewers_select on public.share_trade_reviewers;

create policy share_trade_reviewers_select on public.share_trade_reviewers
for select to authenticated
using (user_id = auth.uid() or public.has_role('admin'::public.app_role));

drop policy if exists share_requests_trade_reviewer_select on public.share_requests;

create policy share_requests_trade_reviewer_select on public.share_requests
for select to authenticated
using (public.can_access_share_request(id, auth.uid()));

drop policy if exists share_requests_trade_restrict on public.share_requests;

create policy share_requests_trade_restrict on public.share_requests
as restrictive for select to authenticated
using (
    type is null
    or type not in ('buy', 'sell')
    or status in ('pending', 'confirmed', 'expired')
    or public.can_access_share_request(id, auth.uid())
);

drop policy if exists share_request_messages_select on public.share_request_messages;

create policy share_request_messages_select on public.share_request_messages
for select to authenticated
using (public.can_access_share_request(request_id, auth.uid()));

commit;
