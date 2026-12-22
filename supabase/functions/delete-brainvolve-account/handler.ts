// Self-service account deletion, required by the app stores. Verifies the
// caller's session, purges their cloud data with their own permissions and
// removes the auth user with the project's secret key. Brainvolve stores no
// media, so deletion completes in one pass without a drain queue. At the end it
// revokes the Sign in with Apple authorization when the owner has set a key;
// that never holds up the deletion.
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

const base64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

/** The short-lived JWT Apple wants as client secret, signed with the .p8 key. */
async function appleSecret(app: string, team: string, id: string, pem: string) {
  const der = atob(
    pem.replace(/-----[^-]+-----/g, "").replace(/\\n|\s/g, ""),
  );
  const signer = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(der, (c) => c.charCodeAt(0)),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  const now = Math.floor(Date.now() / 1000);
  const text = new TextEncoder();
  const unsigned = [
    { alg: "ES256", kid: id },
    {
      iss: team,
      iat: now,
      exp: now + 300,
      aud: "https://appleid.apple.com",
      sub: app,
    },
  ].map((part) => base64url(text.encode(JSON.stringify(part)))).join(".");
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    signer,
    text.encode(unsigned),
  );
  return `${unsigned}.${base64url(new Uint8Array(signature))}`;
}

/**
 * Trades the one-time code of the native sheet for a token and revokes it.
 * False when no key is set or Apple refuses; never throws. The log names the
 * step and nothing about the user.
 */
async function revokeApple(code: unknown, apple: string, timeoutMs: number) {
  const [team, id, pem] = ["TEAM_ID", "KEY_ID", "PRIVATE_KEY"]
    .map((name) => Deno.env.get(`BRAINVOLVE_APPLE_${name}`)?.trim() ?? "");
  if (!team || !id || !pem) return false;
  if (typeof code !== "string" || code === "" || code.length > 2000) {
    return false;
  }
  try {
    const app = "com.apps.winka.brainvolve";
    const client = {
      client_id: app,
      client_secret: await appleSecret(app, team, id, pem),
    };
    const post = (path: string, form: Record<string, string>) =>
      fetch(`${apple}/auth/${path}`, {
        method: "POST",
        body: new URLSearchParams({ ...client, ...form }),
        signal: AbortSignal.timeout(timeoutMs),
      });
    const traded = await post("token", {
      grant_type: "authorization_code",
      code,
    });
    const token = (await traded.json().catch(() => null))?.refresh_token;
    if (!traded.ok || typeof token !== "string") {
      console.error(`Apple token: ${traded.status}`);
      return false;
    }
    const revoked = await post("revoke", {
      token,
      token_type_hint: "refresh_token",
    });
    await revoked.body?.cancel();
    if (!revoked.ok) console.error(`Apple revoke: ${revoked.status}`);
    return revoked.ok;
  } catch (error) {
    console.error(`Apple: ${error instanceof Error ? error.name : "error"}`);
    return false;
  }
}

export async function handle(
  request: Request,
  timeoutMs = 8_000,
  apple = "https://appleid.apple.com",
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
    // Last, because the code works only once: a failure above can be retried.
    if (!user.app_metadata?.providers?.includes?.("apple")) {
      return answer(200, { deleted: true });
    }
    const body = await request.json().catch(() => null);
    return answer(200, {
      deleted: true,
      appleRevoked: await revokeApple(body?.appleCode, apple, timeoutMs),
    });
  } catch {
    // Timeout or network. No account details in the function log.
    return answer(503, { error: "try again" });
  }
}
