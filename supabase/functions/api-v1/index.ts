// Maida SACCO integration API v1.
//
// Server-to-server read API for partners and internal dashboards. It is
// intentionally read-only: money movement stays inside the authenticated app
// and the maker-checker RPCs, where the actor is a real member or staff user.
//
// Authentication: `Authorization: Bearer <api key>`. Only the SHA-256 digest is
// stored in `public.api_clients`. Requests are rate-limited per UTC minute.
//
// Scopes: read:share_state, read:history, read:members, or *.

import { createClient, type SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.45.4';
import {
    extractBearer,
    hasScope,
    hashApiKey,
    normalizeScopes,
} from '../_shared/auth.ts';
import {
    clientIp,
    errorResponse,
    jsonResponse,
    minuteWindow,
    parseIntegerParam,
    rateLimitHeaders,
    requestIdFrom,
} from '../_shared/http.ts';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const CORS = {
    'access-control-allow-origin': '*',
    'access-control-allow-headers': 'authorization, content-type, x-request-id',
    'access-control-allow-methods': 'GET, OPTIONS',
};

let supabase: SupabaseClient | null = null;
if (SUPABASE_URL && SERVICE_ROLE_KEY) {
    supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
        global: { headers: { 'x-application-name': 'maida-api-v1' } },
    });
}

interface ApiClientRow {
    id: string;
    scopes: unknown;
    rate_limit_per_minute: number;
}

interface RequestContext {
    requestId: string;
    clientId: string | null;
}

function routePath(pathname: string): string {
    const marker = '/api-v1';
    const index = pathname.indexOf(marker);
    if (index >= 0) return pathname.slice(index + marker.length) || '/';
    return pathname;
}

function withHeaders(response: Response, headers: Record<string, string>): Response {
    for (const [key, value] of Object.entries(headers)) {
        response.headers.set(key, value);
    }
    return response;
}

async function logCall(
    clientId: string | null,
    request: Request,
    statusCode: number,
    path: string,
): Promise<void> {
    if (!supabase) return;
    try {
        await supabase.from('api_call_log').insert({
            client_id: clientId,
            method: request.method,
            path,
            status_code: statusCode,
            remote_ip: clientIp(request),
            user_agent: request.headers.get('user-agent'),
        });
    } catch {
        // Logging must never change the API response.
    }
}

async function handle(
    request: Request,
    requestId: string,
    context: RequestContext,
): Promise<Response> {
    if (request.method === 'OPTIONS') {
        return new Response(null, { status: 204, headers: { ...CORS, 'x-request-id': requestId } });
    }
    if (request.method !== 'GET') {
        return errorResponse(405, 'method_not_allowed', 'Only GET is supported.', requestId, CORS);
    }

    const url = new URL(request.url);
    const path = routePath(url.pathname);

    if (path === '/' || path === '/health') {
        return jsonResponse(
            {
                status: 'ok',
                service: 'maida-api-v1',
                time: new Date().toISOString(),
            },
            200,
            { ...CORS, 'x-request-id': requestId },
        );
    }

    if (!supabase) {
        return errorResponse(
            500,
            'configuration_error',
            'API is not configured (missing Supabase service credentials).',
            requestId,
            CORS,
        );
    }

    const token = extractBearer(request.headers.get('authorization'));
    if (!token) {
        return errorResponse(
            401,
            'missing_api_key',
            'Provide an API key as a Bearer token.',
            requestId,
            CORS,
        );
    }

    const { data: client, error: clientError } = await supabase
        .from('api_clients')
        .select('id, scopes, rate_limit_per_minute')
        .eq('hashed_key', await hashApiKey(token))
        .eq('active', true)
        .maybeSingle<ApiClientRow>();

    if (clientError) {
        console.error('api_clients lookup failed', clientError);
        return errorResponse(500, 'internal_error', 'Authentication lookup failed.', requestId, CORS);
    }
    if (!client) {
        return errorResponse(401, 'invalid_api_key', 'API key is not valid or is disabled.', requestId, CORS);
    }

    context.clientId = client.id;
    const limit = Math.max(1, Number(client.rate_limit_per_minute) || 60);
    const { data: used, error: rateError } = await supabase.rpc('consume_api_rate_limit', {
        p_client_id: client.id,
        p_window_start: minuteWindow(new Date()).toISOString(),
    });
    if (rateError) {
        console.error('rate-limit RPC failed', rateError);
        return errorResponse(500, 'internal_error', 'Rate limiter failed.', requestId, CORS);
    }

    const usedCount = Number(used ?? 1);
    const limitHeaders = rateLimitHeaders(limit, usedCount);
    if (usedCount > limit) {
        return errorResponse(
            429,
            'rate_limited',
            'Rate limit exceeded for this API key.',
            requestId,
            { ...CORS, ...limitHeaders, 'retry-after': '60' },
        );
    }

    void supabase.rpc('touch_api_client', { p_client_id: client.id });
    const scopes = normalizeScopes(client.scopes);

    if (path === '/v1/share-state') {
        if (!hasScope(scopes, 'read:share_state')) {
            return errorResponse(403, 'insufficient_scope', 'Missing scope read:share_state.', requestId, { ...CORS, ...limitHeaders });
        }
        const { data, error } = await supabase.rpc('get_share_state');
        if (error) {
            console.error('get_share_state failed', error);
            return errorResponse(500, 'internal_error', 'Could not read share state.', requestId, { ...CORS, ...limitHeaders });
        }
        return jsonResponse({ data }, 200, { ...CORS, ...limitHeaders, 'x-request-id': requestId });
    }

    if (path === '/v1/share-history') {
        if (!hasScope(scopes, 'read:history')) {
            return errorResponse(403, 'insufficient_scope', 'Missing scope read:history.', requestId, { ...CORS, ...limitHeaders });
        }
        const limitParam = parseIntegerParam(url.searchParams.get('limit'), 50, 1, 200);
        const beforeRaw = url.searchParams.get('before_version');
        const beforeVersion = beforeRaw === null
            ? null
            : parseIntegerParam(beforeRaw, 0, 0, Number.MAX_SAFE_INTEGER);
        const { data, error } = await supabase.rpc('get_share_history', {
            p_limit: limitParam,
            p_before_version: beforeVersion && beforeVersion > 0 ? beforeVersion : null,
        });
        if (error) {
            console.error('get_share_history failed', error);
            return errorResponse(500, 'internal_error', 'Could not read share history.', requestId, { ...CORS, ...limitHeaders });
        }
        return jsonResponse({ data }, 200, { ...CORS, ...limitHeaders, 'x-request-id': requestId });
    }

    const holdingsMatch = path.match(/^\/v1\/members\/([0-9a-f-]{36})\/holdings$/i);
    if (holdingsMatch) {
        if (!hasScope(scopes, 'read:members')) {
            return errorResponse(403, 'insufficient_scope', 'Missing scope read:members.', requestId, { ...CORS, ...limitHeaders });
        }
        const { data, error } = await supabase.rpc('get_member_holdings_for_api', {
            p_member_id: holdingsMatch[1],
        });
        if (error) {
            console.error('get_member_holdings_for_api failed', error);
            return errorResponse(500, 'internal_error', 'Could not read member holdings.', requestId, { ...CORS, ...limitHeaders });
        }
        if (!data) {
            return errorResponse(404, 'not_found', 'Member not found.', requestId, { ...CORS, ...limitHeaders });
        }
        return jsonResponse({ data }, 200, { ...CORS, ...limitHeaders, 'x-request-id': requestId });
    }

    return errorResponse(404, 'not_found', 'Unknown endpoint.', requestId, { ...CORS, ...limitHeaders });
}

Deno.serve(async (request) => {
    const context: RequestContext = { requestId: requestIdFrom(request), clientId: null };
    const started = performance.now();
    let response: Response;
    try {
        response = await handle(request, context.requestId, context);
    } catch (error) {
        console.error('unhandled api-v1 error', error);
        response = errorResponse(
            500,
            'internal_error',
            'Unexpected server error.',
            context.requestId,
            CORS,
        );
    }
    response = withHeaders(response, {
        'x-request-id': context.requestId,
        'x-response-time-ms': (performance.now() - started).toFixed(1),
    });
    if (request.method !== 'OPTIONS') {
        await logCall(
            context.clientId,
            request,
            response.status,
            routePath(new URL(request.url).pathname),
        );
    }
    return response;
});
