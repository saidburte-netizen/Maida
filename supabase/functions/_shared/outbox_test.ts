import { equal } from 'node:assert/strict';
import {
    backoffSeconds,
    hmacSha256Hex,
    nextAttemptAt,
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
