Deno.serve(async (req) => {
  const url = new URL(req.url);
  if (url.pathname.endsWith('/v1/share-state')) {
    return new Response(JSON.stringify({ status: 'scaffold', message: 'Implement with Supabase service client and API key auth' }), {
      headers: { 'content-type': 'application/json' },
    });
  }
  return new Response(JSON.stringify({ error: 'not_found' }), { status: 404, headers: { 'content-type': 'application/json' } });
});
