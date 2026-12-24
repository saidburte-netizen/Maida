-- Operational roles used by the password-only staff console.
-- Enum values are committed in their own migration so later migrations can
-- safely reference them (PostgreSQL forbids using a new enum value in the
-- transaction that adds it).

alter type public.app_role add value if not exists 'registration_reviewer';
alter type public.app_role add value if not exists 'support';
alter type public.app_role add value if not exists 'cashier';
alter type public.app_role add value if not exists 'loan_officer';
alter type public.app_role add value if not exists 'accountant';
alter type public.app_role add value if not exists 'finance_manager';
