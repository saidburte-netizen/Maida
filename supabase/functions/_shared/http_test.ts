import { deepEqual, equal } from 'node:assert/strict';
import {
    cachedJsonResponse,
    errorResponse,
    etagFor,
    isSuccessStatus,
    minuteWindow,
    parseIntegerParam,
    rateLimitHeaders,
} from './http.ts';

Deno.test('minuteWindow truncates milliseconds, seconds and keeps UTC', () => {
    const window = minuteWindow(new Date('2026-12-02T10:11:12.345Z'));
    equal(window.toISOString(), '2026-12-02T10:11:00.000Z');
});

Deno.test('parseIntegerParam falls back and clamps', () => {
    equal(parseIntegerParam(null, 50, 1, 200), 50);
    equal(parseIntegerParam('', 50, 1, 200), 50);
    equal(parseIntegerParam('nope', 50, 1, 200), 50);
    equal(parseIntegerParam('0', 50, 1, 200), 1);
    equal(parseIntegerParam('999', 50, 1, 200), 200);
    equal(parseIntegerParam('42', 50, 1, 200), 42);
});

Deno.test('isSuccessStatus matches fetch semantics', () => {
    equal(isSuccessStatus(200), true);
    equal(isSuccessStatus(204), true);
    equal(isSuccessStatus(299), true);
    equal(isSuccessStatus(300), false);
    equal(isSuccessStatus(404), false);
    equal(isSuccessStatus(0), false);
});

Deno.test('rateLimitHeaders never report a negative remainder', () => {
    deepEqual(rateLimitHeaders(60, 5), {
        'x-ratelimit-limit': '60',
        'x-ratelimit-remaining': '55',
    });
    deepEqual(rateLimitHeaders(60, 61), {
        'x-ratelimit-limit': '60',
        'x-ratelimit-remaining': '0',
    });
});

Deno.test('etagFor is stable and quoted', async () => {
    const etag = await etagFor('{"a":1}');
    equal(etag.startsWith('"') && etag.endsWith('"'), true);
    equal(etag, await etagFor('{"a":1}'));
    equal(etag === await etagFor('{"a":2}'), false);
});

Deno.test('cachedJsonResponse returns 304 for a matching If-None-Match', async () => {
    const first = await cachedJsonResponse(
        { data: { version: 7 } },
        new Request('https://example.test/v1/share-state'),
        'private, max-age=15',
    );
    equal(first.status, 200);
    const etag = first.headers.get('etag') ?? '';
    equal(etag.length > 2, true);
    equal(first.headers.get('cache-control'), 'private, max-age=15');

    const second = await cachedJsonResponse(
        { data: { version: 7 } },
        new Request('https://example.test/v1/share-state', {
            headers: { 'if-none-match': etag },
        }),
        'private, max-age=15',
    );
    equal(second.status, 304);
    equal(await second.text(), '');
});

Deno.test('errorResponse carries the contract error envelope', async () => {
    const response = errorResponse(403, 'insufficient_scope', 'Missing scope.', 'req-1');
    equal(response.status, 403);
    const body = await response.json();
    deepEqual(body, {
        error: {
            code: 'insufficient_scope',
            message: 'Missing scope.',
            request_id: 'req-1',
        },
    });
    equal(response.headers.get('content-type'), 'application/json; charset=utf-8');
    equal(response.headers.get('cache-control'), 'no-store');
});
