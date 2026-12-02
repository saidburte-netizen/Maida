// Maida SACCO outbox dispatcher.
//
// Invoke from a scheduler (pg_cron, GitHub Actions, cron job) with
// `x-outbox-secret: <OUTBOX_DISPATCH_SECRET>`. Claiming is atomic via
// `claim_outbox_events` (SKIP LOCKED), so multiple dispatchers may run.
//
// Each event is POSTed as JSON to OUTBOX_WEBHOOK_URL with:
//   x-maida-event-id, x-maida-timestamp, x-maida-signature
// The signature is HMAC-SHA256 over `${timestamp}.${raw_body}`, prefixed with
// "sha256=". Receivers must verify it and reject old timestamps.

import { createClient, type SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.45.4';
import { constantTimeEqual } from '../_shared/auth.ts';
import { isSuccessStatus, jsonResponse } from '../_shared/http.ts';
import {
    nextAttemptAt,
    truncateError,
    webhookSignature,
} from '../_shared/outbox.ts';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const DISPATCH_SECRET = Deno.env.get('OUTBOX_DISPATCH_SECRET') ?? '';
const WEBHOOK_URL = Deno.env.get('OUTBOX_WEBHOOK_URL') ?? '';
const WEBHOOK_SECRET = Deno.env.get('OUTBOX_WEBHOOK_SECRET') ?? '';
const BATCH_SIZE = Math.min(
    Math.max(Number(Deno.env.get('OUTBOX_BATCH_SIZE') ?? 50), 1),
    200,
);
const MAX_ATTEMPTS = Math.max(Number(Deno.env.get('OUTBOX_MAX_ATTEMPTS') ?? 10), 1);
const PARK_SECONDS = Math.max(Number(Deno.env.get('OUTBOX_PARK_SECONDS') ?? 2592000), 60);

let supabase: SupabaseClient | null = null;
if (SUPABASE_URL && SERVICE_ROLE_KEY) {
    supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
    });
}

interface OutboxEvent {
    id: string;
    event_type: string;
    payload: Record<string, unknown>;
    created_at: string;
    attempts: number;
}

interface DeliverySummary {
    claimed: number;
    delivered: number;
    retried: number;
    parked: number;
    errors: Array<{ event_id: string; error: string }>;
}

async function deliver(event: OutboxEvent): Promise<Response> {
    const body = JSON.stringify({
        id: event.id,
        event_type: event.event_type,
        payload: event.payload,
        created_at: event.created_at,
        attempts: event.attempts,
    });
    const timestamp = Math.floor(Date.now() / 1000);
    const headers: Record<string, string> = {
        'content-type': 'application/json',
        'user-agent': 'maida-outbox-dispatcher/1.0',
        'x-maida-event-id': event.id,
        'x-maida-event-type': event.event_type,
        'x-maida-timestamp': String(timestamp),
    };
    if (WEBHOOK_SECRET) {
        headers['x-maida-signature'] = await webhookSignature(
            WEBHOOK_SECRET,
            timestamp,
            body,
        );
    }

    return fetch(WEBHOOK_URL, {
        method: 'POST',
        headers,
        body,
        signal: AbortSignal.timeout(10_000),
    });
}

async function run(): Promise<DeliverySummary> {
    if (!supabase) throw new Error('missing Supabase service credentials');
    if (!WEBHOOK_URL) throw new Error('OUTBOX_WEBHOOK_URL is not configured');

    const summary: DeliverySummary = {
        claimed: 0,
        delivered: 0,
        retried: 0,
        parked: 0,
        errors: [],
    };

    const { data: events, error: claimError } = await supabase.rpc('claim_outbox_events', {
        p_limit: BATCH_SIZE,
        p_lease_seconds: 120,
    });
    if (claimError) throw new Error(`claim_outbox_events failed: ${claimError.message}`);

    for (const raw of (events ?? []) as OutboxEvent[]) {
        summary.claimed += 1;

        if (raw.attempts > MAX_ATTEMPTS) {
            const parkedUntil = new Date(Date.now() + PARK_SECONDS * 1000);
            await supabase.rpc('complete_outbox_event', {
                p_event_id: raw.id,
                p_delivered: false,
                p_error: `parked after ${raw.attempts} attempts`,
                p_next_attempt_at: parkedUntil.toISOString(),
            });
            summary.parked += 1;
            continue;
        }

        try {
            const response = await deliver(raw);
            if (isSuccessStatus(response.status)) {
                await supabase.rpc('complete_outbox_event', {
                    p_event_id: raw.id,
                    p_delivered: true,
                });
                summary.delivered += 1;
            } else {
                const detail = truncateError(
                    `${response.status} ${response.statusText}: ${await response.text()}`,
                );
                await supabase.rpc('complete_outbox_event', {
                    p_event_id: raw.id,
                    p_delivered: false,
                    p_error: detail,
                    p_next_attempt_at: nextAttemptAt(new Date(), raw.attempts).toISOString(),
                });
                summary.retried += 1;
                summary.errors.push({ event_id: raw.id, error: detail });
            }
        } catch (error) {
            const detail = truncateError(error);
            await supabase.rpc('complete_outbox_event', {
                p_event_id: raw.id,
                p_delivered: false,
                p_error: detail,
                p_next_attempt_at: nextAttemptAt(new Date(), raw.attempts).toISOString(),
            });
            summary.retried += 1;
            summary.errors.push({ event_id: raw.id, error: detail });
        }
    }

    return summary;
}

Deno.serve(async (request) => {
    if (request.method !== 'POST') {
        return jsonResponse({ error: { code: 'method_not_allowed', message: 'Use POST.' } }, 405);
    }
    const supplied = request.headers.get('x-outbox-secret') ?? '';
    if (!DISPATCH_SECRET || !constantTimeEqual(supplied, DISPATCH_SECRET)) {
        return jsonResponse({ error: { code: 'forbidden', message: 'Invalid dispatch secret.' } }, 403);
    }

    try {
        const summary = await run();
        return jsonResponse({ data: summary }, 200);
    } catch (error) {
        console.error('outbox dispatch failed', error);
        return jsonResponse(
            { error: { code: 'dispatch_failed', message: truncateError(error) } },
            500,
        );
    }
});
