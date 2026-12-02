begin;

create extension if not exists pgcrypto;

do $$ begin
  create type public.app_role as enum ('member','secretary','treasurer','board_chair','control_committee','admin');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.member_status as enum ('draft','pending_review','verified','rejected','suspended');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.request_status as enum ('pending','confirmed','rejected','cancelled','expired');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.cash_direction as enum ('in','out');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.cash_category as enum ('share_purchase','share_redemption','deposit','withdrawal','expense','income','adjustment');
exception when duplicate_object then null; end $$;

commit;
