-- Share trade workflow statuses. Enum values are committed in their own
-- migration because PostgreSQL forbids using a new enum value in the same
-- transaction that adds it. Forward-only and safe to re-run.

alter type public.request_status add value if not exists 'open';
alter type public.request_status add value if not exists 'in_review';
alter type public.request_status add value if not exists 'approved';
alter type public.request_status add value if not exists 'completed';
