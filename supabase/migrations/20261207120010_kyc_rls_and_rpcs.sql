-- Maida SACCO: KYC RLS, storage policies, and review RPCs.
-- Forward-only and additive. Safe to re-run where possible.

begin;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.members_kyc_profile enable row level security;
alter table public.kyc_submissions enable row level security;
alter table public.kyc_documents enable row level security;
alter table public.kyc_submission_events enable row level security;
alter table public.role_permissions enable row level security;

drop policy if exists members_kyc_profile_select_own on public.members_kyc_profile;
create policy members_kyc_profile_select_own on public.members_kyc_profile
for select to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'));

drop policy if exists members_kyc_profile_insert_own on public.members_kyc_profile;
create policy members_kyc_profile_insert_own on public.members_kyc_profile
for insert to authenticated
with check (member_id = auth.uid());

drop policy if exists members_kyc_profile_update_own on public.members_kyc_profile;
create policy members_kyc_profile_update_own on public.members_kyc_profile
for update to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'))
with check (member_id = auth.uid() or public.has_permission('review_kyc'));

drop policy if exists kyc_submissions_select on public.kyc_submissions;
create policy kyc_submissions_select on public.kyc_submissions
for select to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'));

drop policy if exists kyc_submissions_insert_own on public.kyc_submissions;
create policy kyc_submissions_insert_own on public.kyc_submissions
for insert to authenticated
with check (member_id = auth.uid());

drop policy if exists kyc_submissions_update on public.kyc_submissions;
create policy kyc_submissions_update on public.kyc_submissions
for update to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'))
with check (member_id = auth.uid() or public.has_permission('review_kyc'));

drop policy if exists kyc_documents_select on public.kyc_documents;
create policy kyc_documents_select on public.kyc_documents
for select to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'));

drop policy if exists kyc_documents_insert_own on public.kyc_documents;
create policy kyc_documents_insert_own on public.kyc_documents
for insert to authenticated
with check (member_id = auth.uid());

drop policy if exists kyc_documents_update on public.kyc_documents;
create policy kyc_documents_update on public.kyc_documents
for update to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'))
with check (member_id = auth.uid() or public.has_permission('review_kyc'));

drop policy if exists kyc_submission_events_select on public.kyc_submission_events;
create policy kyc_submission_events_select on public.kyc_submission_events
for select to authenticated
using (member_id = auth.uid() or public.has_permission('review_kyc'));

drop policy if exists role_permissions_select on public.role_permissions;
create policy role_permissions_select on public.role_permissions
for select to authenticated
using (true);

-- Storage: tighten staff read to review_kyc permission (replace old broad staff policy).
do $$
begin
  if to_regclass('storage.objects') is not null then
    execute 'drop policy if exists member_ids_staff_select on storage.objects';
    execute $policy$
      create policy member_ids_staff_select on storage.objects
      for select to authenticated
      using (
        bucket_id = 'member-ids'
        and public.has_permission('review_kyc')
      )
    $policy$;
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function public.kyc_assert_not_self_review(p_member_id uuid, p_actor uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if p_member_id = p_actor then
    raise exception 'forbidden: a staff member cannot review themselves';
  end if;
end;
$$;

create or replace function public.kyc_log_event(
  p_submission_id uuid,
  p_member_id uuid,
  p_actor_id uuid,
  p_event_type text,
  p_note text default null,
  p_payload jsonb default '{}'::jsonb
) returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.kyc_submission_events(submission_id, member_id, actor_id, event_type, note, payload)
  values (p_submission_id, p_member_id, p_actor_id, p_event_type, p_note, coalesce(p_payload,'{}'::jsonb));
end;
$$;

commit;
