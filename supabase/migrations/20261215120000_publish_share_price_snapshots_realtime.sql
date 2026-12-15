-- Live share price needs realtime events from both share_state and its
-- published snapshots. share_state is already in supabase_realtime; add the
-- snapshot table too, guarded so re-applying the migration is safe.
-- Additive/forward-only. No begin/commit, matching the live-price migration.

do $$
begin
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
        if not exists (
            select 1
            from pg_publication_tables
            where pubname = 'supabase_realtime'
              and schemaname = 'public'
              and tablename = 'share_price_snapshots'
        ) then
            alter publication supabase_realtime add table public.share_price_snapshots;
        end if;
    end if;
end
$$;

alter table public.share_price_snapshots replica identity full;
