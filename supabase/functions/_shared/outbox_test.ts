import { equal } from 'node:assert/strict';
import {
    backoffSeconds,
    hmacSha256Hex,
    nextAttemptAt,
    postOutboxWebhook,
    truncateError,
    webhookSignature,
} from './outbox.ts';

Deno.test('backoffSeconds doubles from 30s and caps at one hour', () => {
    equal(backoffSeconds(1), 30);
    equal(backoffSeconds(2), 60);
    equal(backoffSeconds(3), 120);
    equal(backoffSeconds(8), 3600);
    equal(backoffSeconds(30), 3600);
    equal(backoffSeconds(0), 30);
    equal(backoffSeconds(-10), 30);
});

Deno.test('nextAttemptAt adds the backoff to the supplied clock', () => {
    const now = new Date('2026-12-02T00:00:00.000Z');
    equal(nextAttemptAt(now, 1).toISOString(), '2026-12-02T00:00:30.000Z');
    equal(nextAttemptAt(now, 2).toISOString(), '2026-12-02T00:01:00.000Z');
    equal(nextAttemptAt(now, 99).toISOString(), '2026-12-02T01:00:00.000Z');
});

Deno.test('truncateError is bounded and preserves short text', () => {
    equal(truncateError('short'), 'short');
    equal(truncateError(new Error('boom')), 'boom');
    const truncated = truncateError('x'.repeat(5000), 100);
    equal(truncated.length, 100);
    equal(truncated.endsWith('…'), true);
});

Deno.test('hmacSha256Hex matches the published test vector', async () => {
    equal(
        await hmacSha256Hex('key', 'The quick brown fox jumps over the lazy dog'),
        'f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8',
    );
});

Deno.test('webhookSignature binds timestamp and body', async () => {
    const signature = await webhookSignature('whsec', 1700000000, '{"a":1}');
    equal(signature.startsWith('sha256='), true);
    equal(signature.length, 'sha256='.length + 64);
    equal(
        signature,
        `sha256=${await hmacSha256Hex('whsec', '1700000000.{"a":1}')}`,
    );
    const other = await webhookSignature('whsec', 1700000001, '{"a":1}');
    equal(signature === other, false);
});

Deno.test('postOutboxWebhook signs the exact body with an injected fetch', async () => {
    let capturedUrl = '';
    let capturedInit: RequestInit | undefined;
    const fetchImpl = ((input: RequestInfo | URL, init?: RequestInit) => {
        capturedUrl = String(input);
        capturedInit = init;
        return Promise.resolve(new Response('accepted', { status: 202 }));
    }) as typeof fetch;

    const event = {
        id: 'e0000000-0000-4000-8000-000000000001',
        event_type: 'state.updated',
        payload: { version: 12 },
        created_at: '2026-12-03T00:00:00.000Z',
        attempts: 2,
    };
    const response = await postOutboxWebhook(
        fetchImpl,
        'https://partner.test/hook',
        event,
        'whsec',
        1700000000,
    );

    equal(response.status, 202);
    equal(capturedUrl, 'https://partner.test/hook');
    equal(capturedInit?.method, 'POST');
    const headers = new Headers(capturedInit?.headers);
    equal(headers.get('x-maida-event-id'), event.id);
    equal(headers.get('x-maida-event-type'), event.event_type);
    equal(headers.get('x-maida-timestamp'), '1700000000');
    const body = String(capturedInit?.body);
    equal(
        headers.get('x-maida-signature'),
        `sha256=${await hmacSha256Hex('whsec', `1700000000.${body}`)}`,
    );
    equal(JSON.parse(body).payload.version, 12);
});
