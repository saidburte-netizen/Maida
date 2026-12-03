// Pure helpers shared by Edge Functions. No Supabase imports here, so these
// modules can be unit-tested by `deno test` without network access.

/** Integration API keys are sent as `X-API-Key`, never as a bearer JWT. */
export function extractApiKey(header: string | null): string | null {
    if (!header) return null;
    const value = header.trim();
    return value.length > 0 ? value : null;
}

/** SHA-256 hex digest used for API keys, ETags and signatures. */
export async function sha256Hex(value: string): Promise<string> {
    const digest = await crypto.subtle.digest(
        'SHA-256',
        new TextEncoder().encode(value),
    );
    return [...new Uint8Array(digest)]
        .map((byte) => byte.toString(16).padStart(2, '0'))
        .join('');
}

/** SHA-256 hex digest of the API key. Only the digest is stored. */
export async function hashApiKey(apiKey: string): Promise<string> {
    return await sha256Hex(apiKey);
}

export function normalizeScopes(value: unknown): string[] {
    if (!Array.isArray(value)) return [];
    return value.filter((scope): scope is string => typeof scope === 'string');
}

export function hasScope(granted: string[], required: string): boolean {
    return granted.includes('*') || granted.includes(required);
}

/** Constant-time string comparison for shared secrets and API keys. */
export function constantTimeEqual(left: string, right: string): boolean {
    const a = new TextEncoder().encode(left);
    const b = new TextEncoder().encode(right);
    if (a.length !== b.length) return false;
    let difference = 0;
    for (let index = 0; index < a.length; index += 1) {
        difference |= a[index] ^ b[index];
    }
    return difference === 0;
}
