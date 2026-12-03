-- ============================================================================
-- LOCAL / DEVELOPMENT SEED ONLY
-- ============================================================================
-- supabase db reset loads this file after migrations. It is never applied to
-- staging or production by db-deploy.yml (deploy uses migrations only).
--
-- The seeded admin uses the local test phone number 251900000001 with test OTP
-- 123456 (configured in supabase/config.toml). Change or remove this account
-- before sharing a staging environment.
-- ============================================================================

set search_path = public, extensions;

-- Launch parameters. These are defaults, not schema constants: operations can
-- change them later through the approved RPCs.
insert into public.app_settings (key, value, description)
values
    ('currency', '"ETB"'::jsonb, 'Reporting currency'),
    ('offer_price_etb', '100.00'::jsonb, 'Initial face/offer price per share'),
    ('authorized_shares', '100000'::jsonb, 'Initial authorized share count'),
    ('approval_threshold_etb', '10000.00'::jsonb, 'Cash outflows above this need maker-checker'),
    ('id_rejection_retention_days', '30'::jsonb, 'Retention before rejected ID documents are deleted'),
    ('email_otp_fallback_enabled', 'false'::jsonb, 'Enable email OTP fallback at the auth layer'),
    ('organization_name', '"Maida SACCO"'::jsonb, 'Legal trading name')
on conflict (key) do update
set value = excluded.value,
    description = excluded.description,
    updated_at = now();

-- Local-only administrator. Password is intentionally a local development
-- value and is never used in staging or production.
insert into auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    phone,
    phone_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at
)
values (
    '00000000-0000-0000-0000-000000000000',
    '00000000-0000-0000-0000-000000000001',
    'authenticated',
    'authenticated',
    'admin@maida.local',
    crypt('local-dev-only', gen_salt('bf')),
    now(),
    '251900000001',
    now(),
    '{"provider":"phone","providers":["phone"]}'::jsonb,
    '{"full_name":"Local Administrator"}'::jsonb,
    now(),
    now()
)
on conflict (id) do nothing;

update public.members
set full_name = 'Local Administrator',
    email = 'admin@maida.local',
    town = 'Addis Ababa',
    occupation = 'Administrator',
    status = 'verified',
    reviewed_at = now(),
    updated_at = now()
where id = '00000000-0000-0000-0000-000000000001';

insert into public.staff_roles (user_id, role, granted_by, granted_at)
values (
    '00000000-0000-0000-0000-000000000001',
    'admin',
    '00000000-0000-0000-0000-000000000001',
    now()
)
on conflict (user_id, role) do nothing;
