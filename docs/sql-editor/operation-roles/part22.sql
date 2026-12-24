-- Maida operation roles/authorization deploy part 22
-- Source: supabase/migrations/20261223090400_demo_seed_helpers.sql
-- Run parts in numeric order in the Supabase SQL Editor.

begin;

create or replace function public.service_seed_demo_member(
    p_actor uuid,
    p_user_id uuid,
    p_full_name text,
    p_email text,
    p_phone text,
    p_town text,
    p_occupation text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_name text := btrim(p_full_name);
    v_email text := lower(nullif(btrim(p_email), ''));
    v_phone text := nullif(btrim(p_phone), '');
    v_member public.members;
    v_before jsonb;
    v_holding public.member_holdings;
    v_state public.share_state;
    v_before_state jsonb;
    v_share_ledger public.share_ledger;
    v_cash_ledger public.cash_ledger;
    v_delta bigint;
    v_amount numeric(18, 2);
    v_course public.courses;
    v_offering public.course_offerings;
    v_enrollment public.course_enrollments;
    v_notification public.notifications;
    v_notification_created boolean := false;
begin
    perform public.service_require_active_admin(p_actor);
    select * into v_member from public.members where id = p_user_id;
    if not found then
        raise exception 'validation_failed: demo member auth user not found';
    end if;
    if nullif(v_name, '') is null or v_email is null then
        raise exception 'validation_failed: demo member name and email are required';
    end if;

    select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) into v_before
    from (
        select jsonb_build_object(
            'member', to_jsonb(m),
            'roles', coalesce((select jsonb_agg(sr.role order by sr.role)
                from public.staff_roles as sr where sr.user_id = m.id), '[]'::jsonb)
        ) as t
        from public.members as m where m.id = p_user_id
    ) as existing;

    update public.members
    set full_name = v_name,
        email = v_email,
        phone = v_phone,
        town = coalesce(nullif(btrim(p_town), ''), town),
        occupation = coalesce(nullif(btrim(p_occupation), ''), occupation),
        status = 'verified',
        reviewed_by = p_actor,
        reviewed_at = clock_timestamp(),
        review_note = 'Demo account seeded',
        id_photo_path = null
    where id = p_user_id
    returning * into v_member;

    delete from public.staff_profiles where user_id = p_user_id;
    delete from public.staff_roles where user_id = p_user_id;
    update public.staff_duty_assignments
    set ended_at = clock_timestamp()
    where user_id = p_user_id and ended_at is null;

    -- Ensure a realistic share holding while preserving ledger/state integrity.
    select * into v_holding
    from public.member_holdings
    where member_id = p_user_id
    for update;
    v_delta := 25 - coalesce(v_holding.shares, 0);
    if v_delta > 0 then
        select * into v_state from public.share_state where id = 1 for update;
        if not found then
            raise exception 'server_error: share state missing';
        end if;
        if v_delta > v_state.authorized_shares - v_state.sold_shares then
            raise exception 'validation_failed: not enough authorized shares for demo seed';
        end if;
        v_before_state := to_jsonb(v_state);
        v_amount := round(v_delta * v_state.offer_price, 2);

        insert into public.share_ledger (
            member_id, kind, shares, price_per_share, amount,
            idempotency_key, created_by
        ) values (
            p_user_id, 'issue', v_delta, v_state.offer_price, v_amount,
            gen_random_uuid(), p_actor
        ) returning * into v_share_ledger;

        insert into public.cash_ledger (
            direction, category, amount, memo, payment_ref,
            ref_share_ledger_id, idempotency_key, created_by
        ) values (
            'in', 'share_purchase', v_amount, 'Demo share seeding',
            'DEMO-SEED', v_share_ledger.id, gen_random_uuid(), p_actor
        ) returning * into v_cash_ledger;

        update public.share_state
        set sold_shares = sold_shares + v_delta,
            sold_value = sold_value + v_amount,
            pooled_cash = pooled_cash + v_amount
        where id = 1;

        insert into public.member_holdings (member_id, shares)
        values (p_user_id, v_delta)
        on conflict (member_id) do update
        set shares = public.member_holdings.shares + excluded.shares;

        perform public.apply_state_change(
            p_actor, 'demo.seed_share_issue', 'member_holdings',
            p_user_id::text, v_before_state,
            jsonb_build_object(
                'shares_issued', v_delta,
                'price_per_share', public.format_money(v_state.offer_price),
                'amount', public.format_money(v_amount),
                'share_ledger_id', v_share_ledger.id,
                'cash_ledger_id', v_cash_ledger.id
            ),
            null, 'demo.account_seeded',
            jsonb_build_object('user_id', p_user_id, 'shares_issued', v_delta)
        );
    end if;

    -- Published demo course + approved enrollment.
    insert into public.courses (
        code, title, title_am, title_om, summary, description,
        category, status, created_by
    ) values (
        'demo-financial-literacy',
        'Financial literacy essentials',
        'የፋይናንስ እውቀት መሠረታዊ ነገሮች',
        'Barnoota faayidaa maallaqaa',
        'A short demo course on saving, shares and cooperative finance.',
        'Learn how member savings become share capital and how the cooperative shares value.',
        'financial_literacy', 'published', p_actor
    )
    on conflict (code) do update
    set status = 'published',
        updated_at = clock_timestamp()
    returning * into v_course;

    select * into v_offering
    from public.course_offerings
    where course_id = v_course.id and title = 'Demo orientation'
    order by created_at asc limit 1;
    if not found then
        insert into public.course_offerings (
            course_id, title, starts_on, ends_on, capacity, status, created_by
        ) values (
            v_course.id, 'Demo orientation', current_date, current_date + 90,
            100, 'open', p_actor
        ) returning * into v_offering;
    elsif v_offering.status <> 'open' then
        update public.course_offerings set status = 'open'
        where id = v_offering.id returning * into v_offering;
    end if;

    insert into public.course_enrollments (
        offering_id, member_id, status, decided_by, decided_at, decision_note
    ) values (
        v_offering.id, p_user_id, 'approved', p_actor, clock_timestamp(),
        'Demo enrollment'
    )
    on conflict (offering_id, member_id) do update
    set status = case
            when public.course_enrollments.status = 'completed' then 'completed'
            else 'approved' end,
        decided_by = coalesce(public.course_enrollments.decided_by, excluded.decided_by),
        decided_at = coalesce(public.course_enrollments.decided_at, excluded.decided_at),
        decision_note = coalesce(public.course_enrollments.decision_note, excluded.decision_note)
    returning * into v_enrollment;

    select * into v_notification
    from public.notifications
    where user_id = p_user_id and kind = 'demo_welcome'
    order by created_at asc limit 1;
    if not found then
        insert into public.notifications (user_id, kind, title, body, data)
        values (
            p_user_id,
            'demo_welcome',
            'Welcome to your demo account',
            'Your verified group account is ready with demo shares and a published course.',
            jsonb_build_object('course_id', v_course.id, 'offering_id', v_offering.id)
        ) returning * into v_notification;
        v_notification_created := true;
    end if;

    perform public.write_audit(
        p_actor, 'demo.member_seeded', 'members', p_user_id::text,
        v_before,
        jsonb_build_object(
            'user_id', p_user_id,
            'status', 'verified',
            'holding_shares', (select shares from public.member_holdings where member_id = p_user_id),
            'course_id', v_course.id,
            'offering_id', v_offering.id,
            'enrollment_id', v_enrollment.id,
            'notification_created', v_notification_created
        ),
        null
    );

    return jsonb_build_object(
        'user_id', p_user_id,
        'member_no', v_member.member_no,
        'status', 'verified',
        'shares', (select shares from public.member_holdings where member_id = p_user_id),
        'course_id', v_course.id,
        'offering_id', v_offering.id,
        'enrollment_status', v_enrollment.status,
        'notification_created', v_notification_created
    );
end;
$$;

commit;
