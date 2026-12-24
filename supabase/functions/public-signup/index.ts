// Public password-only sign-up. Creates an already-confirmed auth user with an
// optional phone identity so members never need email/phone OTPs. The service
// role stays inside the Edge runtime and no session is returned here; the app
// follows up with a normal password sign-in.

import { createClient, type SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.45.4';
import { jsonResponse } from '../_shared/http.ts';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const CORS = {
    'access-control-allow-origin': '*',
    'access-control-allow-headers': 'authorization, content-type, apikey, x-client-info',
    'access-control-allow-methods': 'POST, OPTIONS',
};
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE_PATTERN = /^\+?[0-9]{9,15}$/;

let service: SupabaseClient | null = null;
if (SUPABASE_URL && SERVICE_ROLE_KEY) {
    service = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
    });
}

function error(status: number, code: string, message: string): Response {
    return jsonResponse({ error: { code, message } }, status, CORS);
}

Deno.serve(async (request) => {
    if (request.method === 'OPTIONS') {
        return new Response(null, { status: 204, headers: CORS });
    }
    if (request.method !== 'POST') {
        return error(405, 'method_not_allowed', 'Use POST.');
    }
    if (!service) {
        return error(500, 'configuration_error', 'Sign-up is not configured.');
    }

    let body: Record<string, unknown>;
    try {
        body = await request.json();
    } catch {
        return error(400, 'validation_failed', 'A JSON body is required.');
    }
    const rawEmail = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
    const password = typeof body.password === 'string' ? body.password : '';
    const phone = typeof body.phone === 'string' ? body.phone.trim() : '';
    const fullName = typeof body.full_name === 'string' ? body.full_name.trim() : '';

    if (!EMAIL_PATTERN.test(rawEmail) || rawEmail.length > 254) {
        return error(400, 'validation_failed', 'Enter a valid email address.');
    }
    if (password.length < 8 || password.length > 128) {
        return error(400, 'validation_failed', 'Password must be at least 8 characters.');
    }
    if (phone && !PHONE_PATTERN.test(phone)) {
        return error(400, 'validation_failed', 'Enter a valid phone number.');
    }
    if (fullName.length > 160) {
        return error(400, 'validation_failed', 'Full name is too long.');
    }

    const attributes: Record<string, unknown> = {
        email: rawEmail,
        password,
        email_confirm: true,
        user_metadata: { full_name: fullName || null },
    };
    if (phone) {
        attributes.phone = phone;
        attributes.phone_confirm = true;
    }

    const { data: created, error: createError } = await service.auth.admin.createUser(
        attributes as Parameters<typeof service.auth.admin.createUser>[0],
    );
    if (createError || !created.user) {
        const message = createError?.message ?? '';
        const duplicate = /already|exists|registered|duplicate/i.test(message);
        if (!duplicate) console.error('public signup failed', createError);
        return duplicate
            ? error(409, 'conflict', 'An account with this email or phone already exists.')
            : error(500, 'internal_error', 'Could not create the account.');
    }

    return jsonResponse(
        { user_id: created.user.id, email: created.user.email ?? rawEmail },
        201,
        CORS,
    );
});
