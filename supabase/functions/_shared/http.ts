// HTTP helpers shared by the integration API. Pure functions only.

import { sha256Hex } from './auth.ts';

export const JSON_HEADERS = {
    'content-type': 'application/json; charset=utf-8',
    'cache-control': 'no-store',
};

export interface ApiErrorBody {
    error: {
        code: string;
        message: string;
        request_id: string;
    };
}

export function jsonResponse(
    body: unknown,
    status = 200,
    headers: Record<string, string> = {},
): Response {
    return new Response(JSON.stringify(body), {
        status,
        headers: { ...JSON_HEADERS, ...headers },
    });
}

/** A strong ETag derived from the exact response body. */
export async function etagFor(body: string): Promise<string> {
    return `"${await sha256Hex(body)}"`;
}

/**
 * JSON response with a strong ETag and explicit cache policy. Reuses the
 * request's `If-None-Match` to return 304 without re-sending the payload.
 */
export async function cachedJsonResponse(
    body: unknown,
    request: Request,
    cacheControl: string,
    headers: Record<string, string> = {},
): Promise<Response> {
    const raw = JSON.stringify(body);
    const etag = await etagFor(raw);
    const responseHeaders: Record<string, string> = {
        ...JSON_HEADERS,
        'cache-control': cacheControl,
        etag,
        ...headers,
    };
    const ifNoneMatch = request.headers.get('if-none-match');
    if (
        ifNoneMatch &&
        ifNoneMatch.split(',').map((part) => part.trim()).includes(etag)
    ) {
        return new Response(null, { status: 304, headers: responseHeaders });
    }
    return new Response(raw, { status: 200, headers: responseHeaders });
}

export function errorResponse(
    status: number,
    code: string,
    message: string,
    requestId: string,
    headers: Record<string, string> = {},
): Response {
    const body: ApiErrorBody = { error: { code, message, request_id: requestId } };
    return jsonResponse(body, status, headers);
}

export function clientIp(request: Request): string | null {
    const forwarded = request.headers.get('x-forwarded-for');
    if (forwarded) return forwarded.split(',')[0].trim();
    return request.headers.get('x-real-ip');
}

export function parseIntegerParam(
    raw: string | null,
    fallback: number,
    minimum: number,
    maximum: number,
): number {
    if (raw === null || raw.trim() === '') return fallback;
    const value = Number.parseInt(raw, 10);
    if (!Number.isFinite(value)) return fallback;
    return Math.min(Math.max(value, minimum), maximum);
}

/** Start of the UTC minute used by the atomic rate-limit counter. */
export function minuteWindow(date: Date): Date {
    const window = new Date(date);
    window.setUTCSeconds(0, 0);
    return window;
}

export function isSuccessStatus(status: number): boolean {
    return status >= 200 && status < 300;
}

export function requestIdFrom(request: Request): string {
    const supplied = request.headers.get('x-request-id')?.trim();
    if (supplied && /^[A-Za-z0-9._-]{1,128}$/.test(supplied)) return supplied;
    return crypto.randomUUID();
}

export function rateLimitHeaders(limit: number, used: number): Record<string, string> {
    return {
        'x-ratelimit-limit': String(limit),
        'x-ratelimit-remaining': String(Math.max(0, limit - used)),
    };
}
