-- Maida SACCO: private member ID storage and realtime exposure.
-- Realtime is enabled for share_state only; ledgers are never published.
-- Rollback plan: docs/ROLLBACK.md#20261202091200.

begin;

do $$
begin
    if to_regclass('storage.buckets') is not null then
        insert into storage.buckets (
            id, name, public, file_size_limit, allowed_mime_types
        )
        values (
            'member-ids',
            'member-ids',
            false,
            5242880,
            array['image/jpeg', 'image/png', 'application/pdf']
        )
        on conflict (id) do update
        set public = false,
            file_size_limit = excluded.file_size_limit,
            allowed_mime_types = excluded.allowed_mime_types;
    end if;

    if to_regclass('storage.objects') is not null then
        execute 'drop policy if exists member_ids_insert_own on storage.objects';
        execute $policy$
            create policy member_ids_insert_own on storage.objects
            for insert to authenticated
            with check (
                bucket_id = 'member-ids'
                and (storage.foldername(name))[1] = auth.uid()::text
            )
        $policy$;

        execute 'drop policy if exists member_ids_select_own on storage.objects';
        execute $policy$
            create policy member_ids_select_own on storage.objects
            for select to authenticated
            using (
                bucket_id = 'member-ids'
                and (storage.foldername(name))[1] = auth.uid()::text
            )
        $policy$;

        execute 'drop policy if exists member_ids_staff_select on storage.objects';
        execute $policy$
            create policy member_ids_staff_select on storage.objects
            for select to authenticated
            using (
                bucket_id = 'member-ids'
                and public.has_any_role(
                    array['secretary', 'admin']::public.app_role[]
                )
            )
        $policy$;

        execute 'drop policy if exists member_ids_update_own on storage.objects';
        execute $policy$
            create policy member_ids_update_own on storage.objects
            for update to authenticated
            using (
                bucket_id = 'member-ids'
                and (storage.foldername(name))[1] = auth.uid()::text
            )
            with check (
                bucket_id = 'member-ids'
                and (storage.foldername(name))[1] = auth.uid()::text
            )
        $policy$;
    end if;
end
$$;

create or replace function public.list_rejected_id_documents()
returns table (member_id uuid, id_photo_path text, rejected_at timestamptz)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
    v_retention_days integer;
begin
    perform public.require_staff(array['admin']::public.app_role[]);
    v_retention_days := public.setting_numeric('id_rejection_retention_days', 30)::integer;

    return query
    select m.id, m.id_photo_path, m.reviewed_at
    from public.members as m
    where m.status = 'rejected'
      and m.id_photo_path is not null
      and m.reviewed_at < clock_timestamp() - make_interval(days => v_retention_days)
    order by m.reviewed_at asc;
end;
$$;

revoke all on function public.list_rejected_id_documents()
    from public, anon, authenticated;
grant execute on function public.list_rejected_id_documents() to authenticated, service_role;

do $$
declare
    v_table text;
begin
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
        if not exists (
            select 1
            from pg_publication_tables
            where pubname = 'supabase_realtime'
              and schemaname = 'public'
              and tablename = 'share_state'
        ) then
            execute 'alter publication supabase_realtime add table public.share_state';
        end if;

        for v_table in
            select tablename
            from pg_publication_tables
            where pubname = 'supabase_realtime'
              and schemaname = 'public'
              and tablename in ('share_ledger', 'cash_ledger', 'audit_log', 'outbox_events')
        loop
            execute format(
                'alter publication supabase_realtime drop table public.%I',
                v_table
            );
        end loop;
    end if;
end
$$;

alter table public.share_state replica identity full;

commit;
