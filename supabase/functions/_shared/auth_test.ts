import { deepEqual, equal } from 'node:assert/strict';
import {
    constantTimeEqual,
    extractBearer,
    hasScope,
    hashApiKey,
    normalizeScopes,
} from './auth.ts';

Deno.test('extractBearer accepts the standard scheme and nothing else', () => {
    equal(extractBearer('Bearer abc.def'), 'abc.def');
    equal(extractBearer('bearer   spaced-key  '), 'spaced-key');
    equal(extractBearer('Basic abc'), null);
    equal(extractBearer(null), null);
});

Deno.test('hashApiKey is a stable SHA-256 hex digest', async () => {
    equal(
        await hashApiKey('hello'),
        '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
    );
    equal((await hashApiKey('hello')).length, 64);
    equal(await hashApiKey('hello'), await hashApiKey('hello'));
});

Deno.test('normalizeScopes keeps only strings and hasScope supports wildcard', () => {
    deepEqual(normalizeScopes(['read:history', 3, null, 'read:members']), [
        'read:history',
        'read:members',
    ]);
    deepEqual(normalizeScopes('read:history'), []);
    equal(hasScope(['read:history'], 'read:history'), true);
    equal(hasScope(['*'], 'read:members'), true);
    equal(hasScope(['read:history'], 'read:members'), false);
});

Deno.test('constantTimeEqual compares content and length', () => {
    equal(constantTimeEqual('secret', 'secret'), true);
    equal(constantTimeEqual('secret', 'secreT'), false);
    equal(constantTimeEqual('secret', 'secret '), false);
    equal(constantTimeEqual('', ''), true);
});
