// Outbox delivery helpers. Pure functions so retry math and signatures are
// covered by `deno test` without a database or webhook.

export const MAX_BACKOFF_SECONDS = 3600;

/**
 * Exponential backoff with a stable cap:
 * 30s, 60s, 120s, 240s, 480s, 960s, 1920s, 3600s...
 */
export function backoffSeconds(attempts: number): number {
    const safeAttempts = Math.max(1, Math.min(attempts, 30));
    return Math.min(MAX_BACKOFF_SECONDS, 30 * 2 ** (safeAttempts - 1));
}

export function nextAttemptAt(now: Date, attempts: number): Date {
    return new Date(now.getTime() + backoffSeconds(attempts) * 1000);
}

export function truncateError(error: unknown, maximum = 2000): string {
    const text = error instanceof Error ? error.message : String(error);
    return text.length <= maximum ? text : `${text.slice(0, maximum - 1)}…`;
}

async function hmacKey(secret: string): Promise<CryptoKey> {
    return crypto.subtle.importKey(
        'raw',
        new TextEncoder().encode(secret),
        { name: 'HMAC', hash: 'SHA-256' },
        false,
        ['sign'],
    );
}

export async function hmacSha256Hex(secret: string, message: string): Promise<string> {
    const signature = await crypto.subtle.sign(
        'HMAC',
        await hmacKey(secret),
        new TextEncoder().encode(message),
    );
    return [...new Uint8Array(signature)]
        .map((byte) => byte.toString(16).padStart(2, '0'))
        .join('');
}

/** Webhook receivers should verify `sha256(timestamp + "." + raw_body)`. */
export async function webhookSignature(
    secret: string,
    timestamp: number,
    rawBody: string,
): Promise<string> {
    return `sha256=${await hmacSha256Hex(secret, `${timestamp}.${rawBody}`)}`;
}
