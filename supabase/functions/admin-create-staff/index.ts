// Admin-only staff management. Supports three actions in one function:
//   create         - atomic auth user + verified member + single role + profile
//   update         - edit role/profile and disable/enable (also bans/unbans auth)
//   reset_password - set a new password for a staff or member account
// Every database write goes through a service-role RPC that re-validates the
// acting admin and writes an audit row. The caller's JWT identifies the actor.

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
    'registration_reviewer',
    'support',
    'cashier',
    'loan_officer',
    'accountant',
    'finance_manager',
];
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE_PATTERN = /^\+?[0-9]{9,15}$/;
const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

let service: SupabaseClient | null = null;
if (SUPABASE_URL && SERVICE_ROLE_KEY) {
    service = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
    });
}

function error(status: number, code: string, message: string): Response {
    return jsonResponse({ error: { code, message } }, status, CORS);
}

function rpcErrorResponse(failure: { message?: string; code?: string } | null): Response {
    const message = failure?.message ?? 'Database operation failed.';
    if (/validation_failed/i.test(message)) {
        return error(400, 'validation_failed', message.replace(/^validation_failed:\s*/i, ''));
    }
    if (/forbidden/i.test(message)) return error(403, 'forbidden', 'Only an active admin may do that.');
    if (/conflict/i.test(message)) return error(409, 'conflict', 'The request conflicts with existing data.');
    console.error('staff management RPC failed', failure);
    return error(500, 'internal_error', 'Could not update the staff account.');
}

function cleanText(value: unknown): string {
    return typeof value === 'string' ? value.trim() : '';
}

Deno.serve(async (request) => {
    if (request.method === 'OPTIONS') {
        return new Response(null, { status: 204, headers: CORS });
    }
    if (request.method !== 'POST') {
        return error(405, 'method_not_allowed', 'Use POST.');
    }
    if (!service || !ANON_KEY) {
        return error(500, 'configuration_error', 'Staff management is not configured.');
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

    // The RPC re-checks active admin membership with the same rule as has_role.
    const { error: adminError } = await service.rpc('service_require_active_admin', {
        p_actor: caller.id,
    });
    if (adminError) {
        if (/forbidden/i.test(adminError.message)) {
            return error(403, 'forbidden', 'Only an active admin may manage staff.');
        }
        console.error('admin check failed', adminError);
        return error(500, 'internal_error', 'Could not verify admin access.');
    }

    let body: Record<string, unknown>;
    try {
        body = await request.json();
    } catch {
        return error(400, 'validation_failed', 'A JSON body is required.');
    }
    const action = cleanText(body.action) || 'create';

    if (action === 'create') {
        const email = cleanText(body.email).toLowerCase();
        const password = typeof body.password === 'string' ? body.password : '';
        const phone = cleanText(body.phone);
        const displayName = cleanText(body.display_name);
        const title = cleanText(body.title);
        const role = cleanText(body.role);

        if (!EMAIL_PATTERN.test(email) || email.length > 254) {
            return error(400, 'validation_failed', 'Enter a valid email address.');
        }
        if (password.length < 8 || password.length > 128) {
            return error(400, 'validation_failed', 'Password must be at least 8 characters.');
        }
        if (phone && !PHONE_PATTERN.test(phone)) {
            return error(400, 'validation_failed', 'Enter a valid phone number.');
        }
        if (displayName.length < 2 || displayName.length > 160) {
            return error(400, 'validation_failed', 'Display name must be 2 to 160 characters.');
        }
        if (title.length > 120) {
            return error(400, 'validation_failed', 'Title is too long.');
        }
        if (!STAFF_ROLES.includes(role)) {
            return error(400, 'validation_failed', 'Choose a valid staff role.');
        }

        const attributes: Record<string, unknown> = {
            email,
            password,
            email_confirm: true,
            user_metadata: { full_name: displayName },
        };
        if (phone) {
            attributes.phone = phone;
            attributes.phone_confirm = true;
        }
        const { data: created, error: createError } = await service.auth.admin.createUser(
            attributes as Parameters<typeof service.auth.admin.createUser>[0],
        );
        if (createError || !created.user) {
            const duplicate = /already|exists|registered|duplicate|phone/i.test(
                createError?.message ?? '',
            );
            if (!duplicate) console.error('staff auth user creation failed', createError);
            return duplicate
                ? error(409, 'conflict', 'An account with this email or phone already exists.')
                : error(500, 'internal_error', 'Could not create the staff user.');
        }

        const userId = created.user.id;
        const { data, error: provisionError } = await service.rpc('service_provision_staff', {
            p_actor: caller.id,
            p_user_id: userId,
            p_email: email,
            p_phone: phone || null,
            p_display_name: displayName,
            p_title: title || null,
            p_role: role,
        });
        if (provisionError || !data) {
            console.error('staff provisioning failed, rolling back auth user', provisionError);
            await service.auth.admin.deleteUser(userId).catch(() => undefined);
            return provisionError ? rpcErrorResponse(provisionError) : error(500, 'internal_error', 'Could not provision the staff account.');
        }
        return jsonResponse({ data }, 201, CORS);
    }

    if (action === 'update') {
        const userId = cleanText(body.user_id);
        const displayName = cleanText(body.display_name);
        const title = cleanText(body.title);
        const phone = cleanText(body.phone);
        const role = cleanText(body.role);
        const active = body.active;
        if (!UUID_PATTERN.test(userId)) {
            return error(400, 'validation_failed', 'user_id must be a UUID.');
        }
        if (displayName.length < 2 || displayName.length > 160) {
            return error(400, 'validation_failed', 'Display name must be 2 to 160 characters.');
        }
        if (phone && !PHONE_PATTERN.test(phone)) {
            return error(400, 'validation_failed', 'Enter a valid phone number.');
        }
        if (title.length > 120) {
            return error(400, 'validation_failed', 'Title is too long.');
        }
        if (role && !STAFF_ROLES.includes(role)) {
            return error(400, 'validation_failed', 'Choose a valid staff role.');
        }
        if (typeof active !== 'boolean') {
            return error(400, 'validation_failed', 'active must be true or false.');
        }

        const { data: oldRoleRows } = await service
            .from('staff_roles')
            .select('role')
            .eq('user_id', userId);
        const oldRole = Array.isArray(oldRoleRows)
            ? (oldRoleRows.find((row) => row.role === 'admin')?.role ?? oldRoleRows[0]?.role)
            : null;
        const { data: oldProfile } = await service
            .from('staff_profiles')
            .select('display_name, title, phone, active')
            .eq('user_id', userId)
            .maybeSingle<{ display_name: string; title: string | null; phone: string | null; active: boolean }>();
        const { data: oldAuthUser } = await service.auth.admin.getUserById(userId);

        const { data, error: updateError } = await service.rpc('service_update_staff', {
            p_actor: caller.id,
            p_user_id: userId,
            p_display_name: displayName,
            p_title: title || null,
            p_phone: phone || null,
            p_role: role || null,
            p_active: active,
        });
        if (updateError || !data) {
            return updateError ? rpcErrorResponse(updateError) : error(500, 'internal_error', 'Could not update the staff account.');
        }

        const { error: banError } = await service.auth.admin.updateUserById(userId, {
            ban_duration: active ? 'none' : '876000h',
        });
        if (banError) {
            console.error('staff auth ban update failed; compensating role/profile', banError);
            const metadata = (oldAuthUser?.user?.user_metadata ?? {}) as Record<string, unknown>;
            const fallbackName = typeof metadata.full_name === 'string'
                ? metadata.full_name
                : displayName;
            if (oldRole) {
                const { error: compensateError } = await service.rpc('service_update_staff', {
                    p_actor: caller.id,
                    p_user_id: userId,
                    p_display_name: oldProfile?.display_name ?? fallbackName,
                    p_title: oldProfile?.title ?? null,
                    p_phone: oldProfile?.phone ?? oldAuthUser?.user?.phone ?? null,
                    p_role: oldRole,
                    p_active: oldProfile?.active ?? true,
                });
                if (compensateError) {
                    console.error('staff compensation failed after auth ban error', compensateError);
                }
            }
            return error(500, 'internal_error', 'Could not update the sign-in state for this staff account.');
        }
        if (!active) {
            // Best-effort global refresh-token revocation. Database role checks
            // already block every disabled account even if an access token lives.
            try {
                await fetch(`${SUPABASE_URL}/auth/v1/admin/users/${userId}/logout`, {
                    method: 'POST',
                    headers: {
                        apikey: SERVICE_ROLE_KEY,
                        Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
                    },
                });
            } catch (logoutError) {
                console.warn('staff logout revoke failed', logoutError);
            }
        }
        return jsonResponse({ data }, 200, CORS);
    }

    if (action === 'reset_password') {
        const userId = cleanText(body.user_id);
        const password = typeof body.password === 'string' ? body.password : '';
        if (!UUID_PATTERN.test(userId)) {
            return error(400, 'validation_failed', 'user_id must be a UUID.');
        }
        if (password.length < 8 || password.length > 128) {
            return error(400, 'validation_failed', 'Password must be at least 8 characters.');
        }
        const { data: target, error: targetError } = await service.auth.admin.getUserById(userId);
        if (targetError || !target.user) {
            return error(404, 'not_found', 'Account not found.');
        }
        const { data: roles } = await service
            .from('staff_roles')
            .select('role')
            .eq('user_id', userId)
            .limit(1);
        const scope = Array.isArray(roles) && roles.length > 0 ? 'staff' : 'member';
        const { error: passwordError } = await service.auth.admin.updateUserById(userId, {
            password,
        });
        if (passwordError) {
            console.error('password reset failed', passwordError);
            return error(500, 'internal_error', 'Could not reset the password.');
        }
        const { error: auditError } = await service.rpc('service_record_password_reset', {
            p_actor: caller.id,
            p_target: userId,
            p_scope: scope,
        });
        if (auditError) console.error('password reset audit failed', auditError);
        return jsonResponse({ data: { user_id: userId, scope } }, 200, CORS);
    }

    return error(400, 'validation_failed', 'Unknown staff management action.');
});
