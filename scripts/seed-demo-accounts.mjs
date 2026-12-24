#!/usr/bin/env node
/**
 * Idempotently provision live demo accounts through Supabase Auth/PostgREST.
 *
 * Required environment (pass through CI secrets, never commit values):
 *   SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY
 *   DEMO_MEMBER_EMAIL, DEMO_MEMBER_PASSWORD
 *   DEMO_REVIEWER_EMAIL, DEMO_REVIEWER_PASSWORD
 *   DEMO_PENDING_EMAIL, DEMO_PENDING_PASSWORD
 *
 * Optional profile fields:
 *   DEMO_MEMBER_NAME/PHONE/TOWN/OCCUPATION, DEMO_REVIEWER_NAME/PHONE,
 *   DEMO_PENDING_NAME/PHONE
 *
 * The script creates confirmed, non-expiring password accounts, resets any
 * existing account's password/ban state, uploads three placeholder JPEGs for a
 * fresh pending registration when needed, and runs service-only seed RPCs.
 * It prints a status summary without credentials. Passwords stay in env only.
 */

import { createHash, randomUUID } from 'node:crypto';

const SUPABASE_URL = (process.env.SUPABASE_URL ?? '').replace(/\/+$/, '');
const SERVICE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY ?? '';
const ANON_KEY = process.env.SUPABASE_ANON_KEY ?? '';

function required(name) {
    const value = process.env[name] ?? '';
    if (!value.trim()) throw new Error(`Missing required environment variable ${name}`);
    return value.trim();
}

const config = {
    member: {
        email: required('DEMO_MEMBER_EMAIL').toLowerCase(),
        password: required('DEMO_MEMBER_PASSWORD'),
        name: (process.env.DEMO_MEMBER_NAME ?? 'Demo Member').trim(),
        phone: (process.env.DEMO_MEMBER_PHONE ?? '').trim(),
        town: (process.env.DEMO_MEMBER_TOWN ?? 'Addis Ababa').trim(),
        occupation: (process.env.DEMO_MEMBER_OCCUPATION ?? 'Small business owner').trim(),
    },
    reviewer: {
        email: required('DEMO_REVIEWER_EMAIL').toLowerCase(),
        password: required('DEMO_REVIEWER_PASSWORD'),
        name: (process.env.DEMO_REVIEWER_NAME ?? 'Demo Registration Reviewer').trim(),
        phone: (process.env.DEMO_REVIEWER_PHONE ?? '').trim(),
    },
    pending: {
        email: required('DEMO_PENDING_EMAIL').toLowerCase(),
        password: required('DEMO_PENDING_PASSWORD'),
        name: (process.env.DEMO_PENDING_NAME ?? 'Demo Pending Member').trim(),
        phone: (process.env.DEMO_PENDING_PHONE ?? '').trim(),
    },
};

const SEED_ACTOR_EMAIL = (process.env.DEMO_SEED_ADMIN_EMAIL ?? 'seed-automation@maida-demo.app')
    .trim()
    .toLowerCase();

// A valid 8x8 JPEG used only as placeholder KYC document evidence.
const PLACEHOLDER_JPEG = Buffer.from(
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAAIAAgDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD6VooooA//2Q==',
    'base64',
);
const PLACEHOLDER_SHA256 = createHash('sha256').update(PLACEHOLDER_JPEG).digest('hex');

function checkConfig() {
    if (!SUPABASE_URL || !SERVICE_KEY || !ANON_KEY) {
        throw new Error('SUPABASE_URL, SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY are required');
    }
    for (const [role, value] of Object.entries(config)) {
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.email)) {
            throw new Error(`Invalid demo email for ${role}`);
        }
        if (value.password.length < 8 || value.password.length > 128) {
            throw new Error(`Demo password for ${role} must be 8-128 characters`);
        }
    }
}

function serviceHeaders(extra = {}) {
    return {
        apikey: SERVICE_KEY,
        Authorization: `Bearer ${SERVICE_KEY}`,
        ...extra,
    };
}

async function parseBody(response) {
    const text = await response.text();
    if (!text) return null;
    try {
        return JSON.parse(text);
    } catch {
        return text;
    }
}

async function request(label, url, options) {
    const response = await fetch(url, options);
    const body = await parseBody(response);
    if (!response.ok) {
        const detail = typeof body === 'string' ? body : JSON.stringify(body ?? {});
        throw new Error(`${label} failed (${response.status}): ${detail.slice(0, 400)}`);
    }
    return body;
}

async function rest(path, { method = 'GET', body, prefer } = {}) {
    const headers = serviceHeaders({ 'Content-Type': 'application/json' });
    if (prefer) headers.Prefer = prefer;
    return request(`PostgREST ${method} ${path}`, `${SUPABASE_URL}/rest/v1/${path}`, {
        method,
        headers,
        body: body === undefined ? undefined : JSON.stringify(body),
    });
}

async function rpc(name, params) {
    return rest(`rpc/${name}`, { method: 'POST', body: params });
}

async function listAuthUsersByEmail(email) {
    const pageSize = 1000;
    for (let page = 1; page <= 20; page += 1) {
        const body = await request(
            'Auth list users',
            `${SUPABASE_URL}/auth/v1/admin/users?page=${page}&per_page=${pageSize}`,
            { headers: serviceHeaders() },
        );
        const users = Array.isArray(body?.users) ? body.users : Array.isArray(body) ? body : [];
        const found = users.find((user) => String(user.email ?? '').toLowerCase() === email);
        if (found) return found;
        if (users.length < pageSize) return null;
    }
    throw new Error('Too many Auth users to scan; cannot locate demo account by email');
}

async function upsertAuthUser({ email, password, name }) {
    const existing = await listAuthUsersByEmail(email);
    if (!existing) {
        const created = await request(
            'Auth create user',
            `${SUPABASE_URL}/auth/v1/admin/users`,
            {
                method: 'POST',
                headers: serviceHeaders({ 'Content-Type': 'application/json' }),
                body: JSON.stringify({
                    email,
                    password,
                    email_confirm: true,
                    user_metadata: { full_name: name },
                }),
            },
        );
        if (!created?.id) throw new Error('Auth create user returned no id');
        return { id: created.id, created: true };
    }

    // Reset the password, make sure the account is confirmed, clear any ban or
    // expiry, and keep the display metadata in sync so every rerun is usable.
    await request(
        'Auth update user',
        `${SUPABASE_URL}/auth/v1/admin/users/${existing.id}`,
        {
            method: 'PUT',
            headers: serviceHeaders({ 'Content-Type': 'application/json' }),
            body: JSON.stringify({
                password,
                email_confirm: true,
                ban_duration: 'none',
                user_metadata: { ...(existing.user_metadata ?? {}), full_name: name },
            }),
        },
    );
    return { id: existing.id, created: false };
}

async function findActiveAdmin() {
    const admins = await rest('staff_roles?role=eq.admin&select=user_id');
    const ids = [...new Set((admins ?? []).map((row) => row.user_id).filter(Boolean))];
    if (ids.length === 0) return null;
    const profiles = await rest(
        `staff_profiles?user_id=in.(${ids.join(',')})&select=user_id,active`,
    );
    const inactive = new Set(
        (profiles ?? []).filter((row) => row.active === false).map((row) => row.user_id),
    );
    return ids.find((id) => !inactive.has(id)) ?? null;
}

async function ensureSeedActor() {
    const existingAdmin = await findActiveAdmin();
    if (existingAdmin) return { id: existingAdmin, created: false };

    // An empty project has no admin to authorise the service-only seed RPCs.
    // Create one hidden automation actor with a random, never-disclosed
    // password. It is not one of the three human demo accounts.
    const name = 'Demo Seed Automation';
    const auth = await upsertAuthUser({
        email: SEED_ACTOR_EMAIL,
        password: `${randomUUID()}${randomUUID()}`,
        name,
    });
    const now = new Date().toISOString();
    await rest(`members?id=eq.${auth.id}`, {
        method: 'PATCH',
        body: {
            full_name: name,
            email: SEED_ACTOR_EMAIL,
            status: 'verified',
            reviewed_by: auth.id,
            reviewed_at: now,
            review_note: 'Demo seed automation actor',
        },
    });
    await rest('staff_roles?on_conflict=user_id,role', {
        method: 'POST',
        prefer: 'resolution=merge-duplicates,return=representation',
        body: { user_id: auth.id, role: 'admin', granted_by: auth.id },
    });
    await rest('staff_profiles?on_conflict=user_id', {
        method: 'POST',
        prefer: 'resolution=merge-duplicates,return=representation',
        body: {
            user_id: auth.id,
            display_name: name,
            email: SEED_ACTOR_EMAIL,
            active: true,
            created_by: auth.id,
        },
    });
    await rest('audit_log', {
        method: 'POST',
        prefer: 'return=minimal',
        body: {
            actor: auth.id,
            action: 'demo.admin_bootstrapped',
            entity: 'staff_profiles',
            entity_id: auth.id,
            after: { email: SEED_ACTOR_EMAIL, role: 'admin', active: true },
        },
    });
    return { id: auth.id, created: true };
}

async function uploadPlaceholder(path, label) {
    await request(
        `Storage upload ${label}`,
        `${SUPABASE_URL}/storage/v1/object/member-ids/${path
            .split('/')
            .map(encodeURIComponent)
            .join('/')}`,
        {
            method: 'POST',
            headers: serviceHeaders({
                'Content-Type': 'image/jpeg',
                'cache-control': '3600',
                'x-upsert': 'true',
            }),
            body: PLACEHOLDER_JPEG,
        },
    );
    return {
        doc_type: label,
        storage_path: path,
        sha256: PLACEHOLDER_SHA256,
        size_bytes: PLACEHOLDER_JPEG.length,
    };
}

async function verifyPasswordLogin(email, password, label) {
    const response = await fetch(
        `${SUPABASE_URL}/auth/v1/token?grant_type=password`,
        {
            method: 'POST',
            headers: {
                apikey: ANON_KEY,
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({ email, password }),
        },
    );
    const body = await parseBody(response);
    if (!response.ok || !body?.access_token) {
        const code = typeof body === 'object' && body !== null
            ? (body.error_description ?? body.msg ?? body.error ?? 'login failed')
            : 'login failed';
        throw new Error(`${label} password login failed (${response.status}): ${String(code).slice(0, 200)}`);
    }
    // Revoke this verification session so only the caller's app creates durable sessions.
    try {
        await fetch(`${SUPABASE_URL}/auth/v1/logout?scope=local`, {
            method: 'POST',
            headers: {
                apikey: ANON_KEY,
                Authorization: `Bearer ${body.access_token}`,
            },
        });
    } catch {
        // Verification already succeeded; a logout network hiccup is non-fatal.
    }
}

async function seed() {
    checkConfig();
    const actor = await ensureSeedActor();

    const memberAuth = await upsertAuthUser({
        email: config.member.email,
        password: config.member.password,
        name: config.member.name,
    });
    const member = await rpc('service_seed_demo_member', {
        p_actor: actor.id,
        p_user_id: memberAuth.id,
        p_full_name: config.member.name,
        p_email: config.member.email,
        p_phone: config.member.phone || null,
        p_town: config.member.town,
        p_occupation: config.member.occupation,
    });

    const reviewerAuth = await upsertAuthUser({
        email: config.reviewer.email,
        password: config.reviewer.password,
        name: config.reviewer.name,
    });
    const reviewer = await rpc('service_seed_demo_reviewer', {
        p_actor: actor.id,
        p_user_id: reviewerAuth.id,
        p_full_name: config.reviewer.name,
        p_email: config.reviewer.email,
        p_phone: config.reviewer.phone || null,
    });

    const pendingAuth = await upsertAuthUser({
        email: config.pending.email,
        password: config.pending.password,
        name: config.pending.name,
    });
    const activePending = await rest(
        `kyc_submissions?member_id=eq.${pendingAuth.id}&status=in.(submitted,in_review)&select=id,status,version&order=version.desc&limit=1`,
    );
    let pending;
    let pendingReused = false;
    if (Array.isArray(activePending) && activePending.length > 0) {
        pending = activePending[0];
        pendingReused = true;
    } else {
        const prefix = `${pendingAuth.id}/demo/${pendingAuth.id}`;
        const documents = [
            await uploadPlaceholder(`${prefix}/id_front.jpg`, 'id_front'),
            await uploadPlaceholder(`${prefix}/id_back.jpg`, 'id_back'),
            await uploadPlaceholder(`${prefix}/liveness_selfie.jpg`, 'liveness_selfie'),
        ];
        pending = await rpc('service_seed_demo_pending_registration', {
            p_actor: actor.id,
            p_user_id: pendingAuth.id,
            p_full_name: config.pending.name,
            p_email: config.pending.email,
            p_phone: config.pending.phone || null,
            p_submission_id: randomUUID(),
            p_documents: documents,
        });
    }

    await verifyPasswordLogin(config.member.email, config.member.password, 'Demo member');
    await verifyPasswordLogin(config.reviewer.email, config.reviewer.password, 'Demo reviewer');
    await verifyPasswordLogin(config.pending.email, config.pending.password, 'Demo pending member');

    const summary = {
        actor: { id: actor.id, bootstrapped: actor.created },
        member: {
            id: memberAuth.id,
            created: memberAuth.created,
            status: member.status,
            shares: member.shares,
            enrollment_status: member.enrollment_status,
        },
        reviewer: {
            id: reviewerAuth.id,
            created: reviewerAuth.created,
            role: reviewer.role,
            active: reviewer.active,
        },
        pending: {
            id: pendingAuth.id,
            created: pendingAuth.created,
            reused: pendingReused,
            submission_id: pending.submission_id ?? pending.id,
            status: pending.status,
            version: pending.version,
        },
        verified_password_logins: 3,
    };
    console.log(JSON.stringify(summary));
}

seed().catch((error) => {
    console.error(error instanceof Error ? error.message : String(error));
    process.exitCode = 1;
});
