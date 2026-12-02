Deno.serve(async (_req) => {
  // Scaffold: fetch undelivered outbox events, POST to OUTBOX_WEBHOOK_URL with HMAC-SHA256 signature,
  // retry with exponential backoff, mark delivered_at on success.
  return new Response(JSON.stringify({ status: 'scaffold' }), { headers: { 'content-type': 'application/json' } });
});
