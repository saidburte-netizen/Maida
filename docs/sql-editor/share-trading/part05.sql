-- Maida share trading deploy part 05
-- Source: supabase/migrations/20261227100100_share_trade_schema.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

do $$
begin
    if to_regclass('storage.buckets') is not null then
        insert into storage.buckets (
            id, name, public, file_size_limit, allowed_mime_types
        )
        values (
            'share-request-attachments',
            'share-request-attachments',
            false,
            8388608,
            array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
        )
        on conflict (id) do update
        set public = false,
            file_size_limit = excluded.file_size_limit,
            allowed_mime_types = excluded.allowed_mime_types;
    end if;

    if to_regclass('storage.objects') is not null then
        execute 'drop policy if exists share_request_attachments_read on storage.objects';
        execute $policy$
            create policy share_request_attachments_read on storage.objects
            for select to authenticated
            using (
                bucket_id = 'share-request-attachments'
                and public.can_access_share_request(
                    public.share_request_id_from_path(name), auth.uid()
                )
            )
        $policy$;

        execute 'drop policy if exists share_request_attachments_insert on storage.objects';
        execute $policy$
            create policy share_request_attachments_insert on storage.objects
            for insert to authenticated
            with check (
                bucket_id = 'share-request-attachments'
                and public.can_access_share_request(
                    public.share_request_id_from_path(name), auth.uid()
                )
            )
        $policy$;
    end if;
end
$$;

do $$
declare
    v_table text;
begin
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
        foreach v_table in array array['share_requests', 'share_request_messages'] loop
            if not exists (
                select 1
                from pg_publication_tables
                where pubname = 'supabase_realtime'
                  and schemaname = 'public'
                  and tablename = v_table
            ) then
                execute format(
                    'alter publication supabase_realtime add table public.%I',
                    v_table
                );
            end if;
        end loop;
    end if;
end
$$;

commit;
