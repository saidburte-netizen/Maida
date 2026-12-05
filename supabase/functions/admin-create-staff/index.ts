// Creates a staff auth user, grants one role, and marks the member verified.
// The caller must already be an admin. Secrets stay in the Edge runtime; the
// app never receives the service key.

import { createClient, type SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.45.4';
import { jsonResponse } from '../_shared/http.ts';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const ANON_KEY = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
const CORS = {
    'access-control-allow-origin': '*',
    'access-control-allow-headers': 'authorization, content-type, apikey, x-client-info',
    'access-control-allow-methods': 'POST, OPTIONS',
};
const STAFF_ROLES = [
    'secretary',
    'treasurer',
    'board_chair',
    'control_committee',
    'admin',
];
const PHONE_PATTERN = /^\+251[79]\d{8}$/;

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
    if (!service || !ANON_KEY) {
        return error(500, 'configuration_error', 'Staff creation is not configured.');
    }

    const authorization = request.headers.get('authorization') ?? '';
    if (!authorization.toLowerCase().startsWith('bearer ')) {
        return error(401, 'unauthorized', 'A user access token is required.');
    }

    const userClient = createClient(SUPABASE_URL, ANON_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
        global: { headers: { Authorization: authorization } },
    });
    const { data: authData, error: authError } = await userClient.auth.getUser();
    if (authError || !authData.user) {
        return error(401, 'unauthorized', 'The access token is invalid or expired.');
    }
    const caller = authData.user;

    const { data: adminRole, error: roleError } = await service
        .from('staff_roles')
        .select('role')
        .eq('user_id', caller.id)
        .eq('role', 'admin')
        .maybeSingle();
    if (roleError) {
        console.error('admin role lookup failed', roleError);
        return error(500, 'internal_error', 'Could not verify admin access.');
    }
    if (!adminRole) {
        return error(403, 'forbidden', 'Only an admin may create staff accounts.');
    }

    let body: Record<string, unknown>;
    try {
        body = await request.json();
    } catch {
        return error(400, 'validation_failed', 'A JSON body is required.');
    }
    const phone = typeof body.phone === 'string' ? body.phone.trim() : '';
    const password = typeof body.password === 'string' ? body.password : '';
    const displayName = typeof body.display_name === 'string' ? body.display_name.trim() : '';
    const title = typeof body.title === 'string' ? body.title.trim() : '';
    const role = typeof body.role === 'string' ? body.role.trim() : '';

    if (!PHONE_PATTERN.test(phone)) {
        return error(400, 'validation_failed', 'Phone must be a +251 mobile number.');
    }
    if (password.length < 8) {
        return error(400, 'validation_failed', 'Password must be at least 8 characters.');
    }
    if (displayName.length < 2 || displayName.length > 120) {
        return error(400, 'validation_failed', 'Display name must be 2 to 120 characters.');
    }
    if (title.length > 120) {
        return error(400, 'validation_failed', 'Title is too long.');
    }
    if (!STAFF_ROLES.includes(role)) {
        return error(400, 'validation_failed', 'Unknown staff role.');
    }

    const { data: created, error: createError } = await service.auth.admin.createUser({
        phone,
        password,
        phone_confirm: true,
        user_metadata: { full_name: displayName },
    });
    if (createError || !created.user) {
        const duplicate = /already|exists|registered/i.test(createError?.message ?? '');
        console.error('staff auth user creation failed', createError);
        return duplicate
            ? error(409, 'conflict', 'A user with this phone already exists.')
            : error(500, 'internal_error', 'Could not create the staff user.');
    }

    const userId = created.user.id;
    try {
        const { error: memberError } = await service
            .from('members')
            .update({
                full_name: displayName,
                status: 'verified',
                reviewed_by: caller.id,
                reviewed_at: new Date().toISOString(),
            })
            .eq('id', userId);
        if (memberError) throw memberError;

        const { error: grantError } = await service
            .from('staff_roles')
            .insert({ user_id: userId, role, granted_by: caller.id });
        if (grantError) throw grantError;

        const { error: profileError } = await service
            .from('staff_profiles')
            .upsert({
                user_id: userId,
                display_name: displayName,
                title: title || null,
                phone,
                active: true,
                created_by: caller.id,
            });
        if (profileError) throw profileError;

        const { error: auditError } = await service.from('audit_log').insert({
            actor: caller.id,
            action: 'staff.account_created',
            entity: 'staff_profiles',
            entity_id: userId,
            after: { user_id: userId, role, phone, display_name: displayName },
        });
        if (auditError) console.error('staff audit write failed', auditError);

        return jsonResponse(
            { user_id: userId, role, phone, display_name: displayName },
            201,
            CORS,
        );
    } catch (failure) {
        console.error('staff provisioning failed, rolling back auth user', failure);
        await service.auth.admin.deleteUser(userId).catch(() => undefined);
        return error(500, 'internal_error', 'Could not provision the staff account.');
    }
});
