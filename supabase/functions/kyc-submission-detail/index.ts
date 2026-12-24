import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.45.4';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const ANON_KEY = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const CORS = {
    'access-control-allow-origin': '*',
    'access-control-allow-headers': 'authorization, content-type, apikey, x-client-info',
    'access-control-allow-methods': 'POST, OPTIONS',
};

function respond(body: unknown, status: number): Response {
    return new Response(JSON.stringify(body), {
        status,
        headers: {
            ...CORS,
            'cache-control': 'no-store',
            'content-type': 'application/json; charset=utf-8',
        },
    });
}

Deno.serve(async (request) => {
    if (request.method === 'OPTIONS') {
        return new Response(null, { status: 204, headers: CORS });
    }
    if (request.method !== 'POST') {
        return respond({ error: { code: 'method_not_allowed' } }, 405);
    }

    const authorization = request.headers.get('authorization') ?? '';
    const token = authorization.match(/^Bearer\s+(.+)$/i)?.[1];
    if (!token || !SUPABASE_URL || !ANON_KEY || !SERVICE_ROLE_KEY) {
        return respond({ error: { code: 'unauthorized' } }, 401);
    }

    let payload: unknown;
    try {
        payload = await request.json();
    } catch {
        return respond({ error: { code: 'invalid_request' } }, 400);
    }
    if (
        typeof payload !== 'object'
        || payload === null
        || !('submission_id' in payload)
        || typeof payload.submission_id !== 'string'
        || !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(payload.submission_id)
    ) {
        return respond({ error: { code: 'invalid_request' } }, 400);
    }

    const userClient = createClient(SUPABASE_URL, ANON_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
        global: { headers: { Authorization: `Bearer ${token}` } },
    });
    const { data: userResult, error: authError } = await userClient.auth.getUser(token);
    if (authError || !userResult.user) {
        return respond({ error: { code: 'unauthorized' } }, 401);
    }

    const { data: detail, error: detailError } = await userClient.rpc(
        'get_submission_detail',
        { p_submission_id: payload.submission_id },
    );
    if (detailError || typeof detail !== 'object' || detail === null) {
        const forbidden = detailError?.message.includes('forbidden') ?? false;
        return respond(
            { error: { code: forbidden ? 'forbidden' : 'not_found' } },
            forbidden ? 403 : 404,
        );
    }

    const rawDocuments = (detail as { documents?: unknown }).documents;
    if (!Array.isArray(rawDocuments)) {
        return respond({ error: { code: 'invalid_submission' } }, 500);
    }
    // Show only the latest version of each document type so replacements
    // after a needs-changes request replace the old preview cleanly.
    const latestByType = new Map<string, Record<string, unknown>>();
    for (const raw of rawDocuments) {
        if (typeof raw !== 'object' || raw === null) {
            return respond({ error: { code: 'invalid_submission' } }, 500);
        }
        const doc = raw as Record<string, unknown>;
        const docType = typeof doc.doc_type === 'string' ? doc.doc_type : '';
        const current = latestByType.get(docType);
        const isNewer = !current
            || String(doc.created_at ?? '') > String(current.created_at ?? '')
            || (String(doc.created_at ?? '') === String(current.created_at ?? '')
                && String(doc.id ?? '') > String(current.id ?? ''));
        if (isNewer) latestByType.set(docType, doc);
    }
    const documents = [...latestByType.values()].sort((a, b) =>
        String(a.doc_type ?? '').localeCompare(String(b.doc_type ?? ''))
    );

    const serviceClient = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
    });
    const signedDocuments = [];
    for (const document of documents) {
        if (typeof document.storage_path !== 'string') {
            return respond({ error: { code: 'invalid_submission' } }, 500);
        }
        const { data, error } = await serviceClient.storage
            .from('member-ids')
            .createSignedUrl(document.storage_path, 60);
        if (error || !data?.signedUrl) {
            return respond({ error: { code: 'document_unavailable' } }, 500);
        }
        const { storage_path: _storagePath, ...safeDocument } = document;
        signedDocuments.push({
            ...safeDocument,
            signed_url: data.signedUrl,
            expires_in: 60,
        });
    }

    return respond({
        data: { ...(detail as Record<string, unknown>), documents: signedDocuments },
    }, 200);
});
