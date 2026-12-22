// Self-service account deletion, required by the app stores. Verifies the
// caller's session, purges their cloud data with their own permissions and
// removes the auth user with the project's secret key. Brainvolve stores no
// media, so deletion completes in one pass without a drain queue.
//
// Safe to repeat: every step may already have happened in an earlier call
// whose answer got lost.

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers":
    "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "access-control-allow-methods": "POST, OPTIONS",
};

function answer(status: number, body: object) {
  return Response.json(body, { status, headers: cors });
}

/** New-format keys come as a JSON dictionary; older projects have one each. */
function key(dictionary: string, legacy: string) {
  try {
    const value = JSON.parse(Deno.env.get(dictionary) ?? "{}")?.default;
    if (typeof value === "string" && value !== "") return value;
  } catch {
    // Fall through to the legacy key.
  }
  return Deno.env.get(legacy) ?? "";
}

/** Seconds a provider sign-in counts as proof that the owner is asking. */
const confirmedFor = 600;

/**
 * When the session's owner last signed in with Google or Apple. Refreshing a
 * session does not move this time. Only call it with a token the sign-in
 * service has accepted; the signature is not checked here.
 */
function signedInAt(token: string) {
  try {
    const part = token.split(".")[1].replace(/-/g, "+").replace(/_/g, "/");
    const amr = JSON.parse(atob(part)).amr;
    return Math.max(
      0,
      ...amr.filter((m: { method?: string }) => m.method === "oauth")
        .map((m: { timestamp?: number }) => Number(m.timestamp) || 0),
    );
  } catch {
    return 0;
  }
}

export async function handle(
  request: Request,
  timeoutMs = 8_000,
): Promise<Response> {
  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: cors });
  }
  if (request.method !== "POST") return answer(405, { error: "method" });

  const api = Deno.env.get("SUPABASE_URL") ?? "";
  const secret = key("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
  const publishable = key("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
  if (!api || !secret || !publishable) return answer(500, { error: "setup" });

  const token = (request.headers.get("authorization") ?? "")
    .replace(/^Bearer\s+/i, "").trim();
  if (token.length < 20) return answer(401, { error: "missing token" });

  const call = (path: string, init: RequestInit) =>
    fetch(`${api}/${path}`, {
      ...init,
      signal: AbortSignal.timeout(timeoutMs),
    });
  const asUser = {
    apikey: publishable,
    authorization: `Bearer ${token}`,
    "content-type": "application/json",
  };

  try {
    const found = await call("auth/v1/user", { headers: asUser });
    const user = await found.json().catch(() => null);
    if (!found.ok) {
      // Signature accepted, account gone: an earlier call finished the work.
      const code = user?.error_code ?? user?.code;
      if (code === "user_not_found") return answer(200, { deleted: true });
      if (found.status >= 500 || found.status === 429) {
        return answer(503, { error: "try again" });
      }
      return answer(401, { error: "invalid token" });
    }
    if (typeof user?.id !== "string" || !/^[0-9a-f-]{36}$/i.test(user.id)) {
      return answer(401, { error: "invalid token" });
    }

    if (Date.now() / 1000 - signedInAt(token) > confirmedFor) {
      return answer(403, { error: "confirm" });
    }

    const purged = await call("rest/v1/rpc/brainvolve_purge_own_data", {
      method: "POST",
      headers: asUser,
      body: "{}",
    });
    await purged.body?.cancel();
    if (!purged.ok) return answer(503, { error: "purge failed" });

    const deleted = await call(`auth/v1/admin/users/${user.id}`, {
      method: "DELETE",
      headers: {
        apikey: secret,
        "content-type": "application/json",
        // Only a legacy key is a JWT; sb_secret_ keys go in apikey alone.
        ...(secret.startsWith("sb_")
          ? {}
          : { authorization: `Bearer ${secret}` }),
      },
      body: JSON.stringify({ should_soft_delete: false }),
    });
    await deleted.body?.cancel();
    if (!deleted.ok && deleted.status !== 404) {
      return answer(503, { error: "deletion failed" });
    }
    return answer(200, { deleted: true });
  } catch {
    // Timeout or network. No account details in the function log.
    return answer(503, { error: "try again" });
  }
}
