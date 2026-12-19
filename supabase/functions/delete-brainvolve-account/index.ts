// Self-service account deletion, required by the app stores. Verifies the
// caller's JWT, purges their cloud data through the schema RPC and removes
// the auth user with the service role. Brainvolve stores no media, so
// deletion completes in one pass without a drain queue.
const api = Deno.env.get("SUPABASE_URL") ?? "";
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const publishableKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";

function call(path: string, method: string, token: string, body?: object) {
  return fetch(`${api}/${path}`, {
    method,
    headers: {
      apikey: serviceKey,
      authorization: `Bearer ${token}`,
      "content-type": "application/json",
    },
    body: body == null ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(8_000),
  });
}

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return new Response("method not allowed", { status: 405 });
  }
  const token = (request.headers.get("authorization") ?? "").replace(/^Bearer /, "");
  if (token.length < 20) {
    return new Response("missing token", { status: 401 });
  }
  // Who is calling? The admin endpoint accepts the user's own JWT here
  // because the service key is what authorizes the lookup.
  const userResponse = await fetch(`${api}/auth/v1/user`, {
    headers: { apikey: publishableKey, authorization: `Bearer ${token}` },
    signal: AbortSignal.timeout(8_000),
  });
  if (!userResponse.ok) {
    return new Response("invalid token", { status: 401 });
  }
  const user = await userResponse.json();
  if (typeof user?.id !== "string") {
    return new Response("invalid token", { status: 401 });
  }
  // Purge cloud rows with the user's own permissions, then remove the user.
  const purged = await call("rest/v1/rpc/brainvolve_purge_own_data", "POST", token, {});
  if (!purged.ok) {
    return new Response("purge failed", { status: 500 });
  }
  await purged.body?.cancel();
  const deleted = await call(
    `auth/v1/admin/users/${user.id}`,
    "DELETE",
    serviceKey,
    { should_soft_delete: false },
  );
  if (!deleted.ok && deleted.status !== 404) {
    return new Response("deletion failed", { status: 500 });
  }
  await deleted.body?.cancel();
  return new Response(JSON.stringify({ deleted: true }), {
    headers: { "content-type": "application/json" },
  });
});
