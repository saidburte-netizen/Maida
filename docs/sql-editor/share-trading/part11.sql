-- Maida share trading deploy part 11
-- Source: supabase/migrations/20261227100300_admin_trade_settings.sql
-- Run parts in numeric order in the Supabase SQL Editor.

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

commit;
