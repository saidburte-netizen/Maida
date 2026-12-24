// Returns a short-lived signed URL for a KYC document. Staff roles are checked
// server-side; the storage bucket remains private and no permanent URL is ever
// stored in the database or returned to members.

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
const REVIEWER_ROLES = ['secretary', 'admin', 'registration_reviewer'];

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
        return error(500, 'configuration_error', 'KYC signing is not configured.');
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

    const { data: roles, error: roleError } = await service
        .from('staff_roles')
        .select('role')
        .eq('user_id', authData.user.id)
        .in('role', REVIEWER_ROLES);
    if (roleError) {
        console.error('staff role lookup failed', roleError);
        return error(500, 'internal_error', 'Could not verify staff access.');
    }
    if (!roles || roles.length === 0) {
        return error(403, 'forbidden', 'Only KYC reviewers may view documents.');
    }

    let body: Record<string, unknown>;
    try {
        body = await request.json();
    } catch {
        return error(400, 'validation_failed', 'A JSON body is required.');
    }
    const documentId = typeof body.document_id === 'string' ? body.document_id.trim() : '';
    if (
        !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(
            documentId,
        )
    ) {
        return error(400, 'validation_failed', 'document_id must be a UUID.');
    }

    const { data: document, error: documentError } = await service
        .from('kyc_documents')
        .select('storage_path')
        .eq('id', documentId)
        .maybeSingle<{ storage_path: string }>();
    if (documentError) {
        console.error('kyc document lookup failed', documentError);
        return error(500, 'internal_error', 'Could not load the document.');
    }
    if (!document) {
        return error(404, 'not_found', 'Document not found.');
    }

    const expiresIn = 300;
    const { data: signed, error: signError } = await service.storage
        .from('kyc-documents')
        .createSignedUrl(document.storage_path, expiresIn);
    if (signError || !signed?.signedUrl) {
        console.error('kyc signing failed', signError);
        return error(500, 'internal_error', 'Could not sign the document URL.');
    }

    return jsonResponse(
        { signed_url: signed.signedUrl, expires_in: expiresIn },
        200,
        CORS,
    );
});
