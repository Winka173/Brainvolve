// The delete function against a small copy of the Supabase endpoints.
//   deno test --allow-net --allow-env supabase/tests/delete_account_test.ts
// (build/sqltest/node_modules/.bin/deno, see db.mjs)
import { handle } from "../functions/delete-brainvolve-account/handler.ts";

const id = "00000000-0000-0000-0000-00000000000a";
const jwt = (amr: unknown) =>
  ["{}", JSON.stringify({ sub: id, amr }), "signature"]
    .map((part) => btoa(part).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_"))
    .join(".");
const ago = (seconds: number) => Math.floor(Date.now() / 1000) - seconds;
const token = jwt([{ method: "oauth", timestamp: ago(30) }]);
type Seen = { path: string; method: string; headers: Headers; body: string };
type Mock = { user?: number; userBody?: object; purge?: number; del?: number; slow?: string; trade?: number; revoke?: number };

async function run(
  mock: Mock,
  request: RequestInit & { token?: string | null } = {},
  keys: Record<string, string> = {},
) {
  const seen: Seen[] = [];
  const server = Deno.serve({ port: 0, onListen() {} }, async (r) => {
    const path = new URL(r.url).pathname;
    seen.push({ path, method: r.method, headers: r.headers, body: await r.text() });
    if (mock.slow && path.includes(mock.slow)) {
      await new Promise((done) => setTimeout(done, 400));
    }
    if (path === "/apple/auth/token") {
      return Response.json({ refresh_token: "apple-refresh" }, { status: mock.trade ?? 200 });
    }
    if (path === "/apple/auth/revoke") return new Response(null, { status: mock.revoke ?? 200 });
    if (path === "/auth/v1/user") {
      return Response.json(mock.userBody ?? { id }, { status: mock.user ?? 200 });
    }
    if (path.startsWith("/rest/v1/rpc/")) {
      const status = mock.purge ?? 204;
      return new Response(status === 204 ? null : "{}", { status });
    }
    return Response.json({}, { status: mock.del ?? 200 });
  });
  for (
    const name of ["SUPABASE_SECRET_KEYS", "SUPABASE_PUBLISHABLE_KEYS"]
  ) Deno.env.delete(name);
  for (const name of ["TEAM_ID", "KEY_ID", "PRIVATE_KEY"]) Deno.env.delete(`BRAINVOLVE_APPLE_${name}`);
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "legacy-service");
  Deno.env.set("SUPABASE_ANON_KEY", "legacy-anon");
  Deno.env.set("SUPABASE_URL", `http://127.0.0.1:${server.addr.port}`);
  for (const [name, value] of Object.entries(keys)) Deno.env.set(name, value);
  const headers = new Headers();
  const bearer = request.token === undefined ? token : request.token;
  if (bearer !== null) headers.set("authorization", `Bearer ${bearer}`);
  const response = await handle(
    new Request("http://local/", { method: "POST", ...request, headers }),
    150,
    `http://127.0.0.1:${server.addr.port}/apple`,
  );
  const body = await response.text();
  await server.shutdown();
  return { status: response.status, headers: response.headers, body, seen };
}

function equal(actual: unknown, expected: unknown) {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error(`${JSON.stringify(actual)} is not ${JSON.stringify(expected)}`);
  }
}
const steps = (seen: Seen[]) => seen.map((s) => `${s.method} ${s.path}`);
const gone = { code: 403, error_code: "user_not_found", msg: "User from sub claim in JWT does not exist" };

Deno.test("purges, then deletes the account, with the right keys", async () => {
  const r = await run({});
  equal(r.status, 200);
  equal(steps(r.seen), [
    "GET /auth/v1/user",
    "POST /rest/v1/rpc/brainvolve_purge_own_data",
    `DELETE /auth/v1/admin/users/${id}`,
  ]);
  const [user, purge, del] = r.seen.map((s) => [s.headers.get("apikey"), s.headers.get("authorization")]);
  equal(user, ["legacy-anon", `Bearer ${token}`]);
  equal(purge, ["legacy-anon", `Bearer ${token}`]);
  equal(del, ["legacy-service", "Bearer legacy-service"]);
});
Deno.test("new-format keys: read from the dictionaries, never sent as Bearer", async () => {
  const r = await run({}, {}, {
    SUPABASE_SECRET_KEYS: '{"default":"sb_secret_x"}',
    SUPABASE_PUBLISHABLE_KEYS: '{"default":"sb_publishable_x"}',
  });
  equal(r.status, 200);
  equal(r.seen[0].headers.get("apikey"), "sb_publishable_x");
  equal(r.seen[2].headers.get("apikey"), "sb_secret_x");
  equal(r.seen[2].headers.get("authorization"), null);
});
Deno.test("no key in the environment is a setup error", async () => {
  equal((await run({}, {}, { SUPABASE_SERVICE_ROLE_KEY: "" })).status, 500);
});
Deno.test("missing or short token: 401 and no call at all", async () => {
  for (const bad of [null, "", "short"]) {
    const r = await run({}, { token: bad });
    equal([r.status, r.seen.length], [401, 0]);
  }
});
Deno.test("bad token: 401 and nothing is purged", async () => {
  const r = await run({ user: 403, userBody: { error_code: "bad_jwt" } });
  equal([r.status, r.seen.length], [401, 1]);
});
Deno.test("a strange user id never reaches the admin path", async () => {
  const r = await run({ userBody: { id: "../../x" } });
  equal([r.status, r.seen.length], [401, 1]);
});
Deno.test("sign-in service down: try again, not 'invalid token'", async () => {
  equal((await run({ user: 502, userBody: {} })).status, 503);
});
Deno.test("only a provider sign-in of the last ten minutes may delete", async () => {
  for (
    const amr of [
      [{ method: "oauth", timestamp: ago(660) }],
      [{ method: "otp", timestamp: ago(30) }],
      [{ method: "token_refresh", timestamp: ago(30) }],
      ["oauth"],
      [],
      undefined,
    ]
  ) {
    const r = await run({}, { token: jwt(amr) });
    equal([r.status, r.body, r.seen.length], [403, '{"error":"confirm"}', 1]);
  }
  const both = jwt([{ method: "oauth", timestamp: ago(9000) }, { method: "oauth", timestamp: ago(500) }]);
  equal((await run({}, { token: both })).status, 200);
  // Not a JWT at all, though the sign-in service said yes.
  equal((await run({}, { token: "user-token-0123456789-0123456789" })).status, 403);
});
Deno.test("purge failure stops before the account is deleted", async () => {
  const r = await run({ purge: 500 });
  equal([r.status, r.seen.length], [503, 2]);
});
Deno.test("account already gone counts as deleted", async () => {
  equal((await run({ user: 403, userBody: gone })).status, 200);
  equal((await run({ del: 404 })).status, 200);
});
Deno.test("admin refusal is reported", async () => {
  equal((await run({ del: 403 })).status, 503);
});
Deno.test("a timeout at each step answers 503", async () => {
  for (const slow of ["/user", "/rpc/", "/admin/"]) {
    equal((await run({ slow })).status, 503);
  }
});
const appleUser = { id, app_metadata: { providers: ["google", "apple"] } };
const pair = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
const pkcs8 = new Uint8Array(await crypto.subtle.exportKey("pkcs8", pair.privateKey));
const pem = `-----BEGIN PRIVATE KEY-----\n${btoa(String.fromCharCode(...pkcs8)).replace(/.{64}/g, "$&\n")}\n-----END PRIVATE KEY-----\n`;
const appleKeys = {
  BRAINVOLVE_APPLE_TEAM_ID: "TEAM123456",
  BRAINVOLVE_APPLE_KEY_ID: "KEY1234567",
  BRAINVOLVE_APPLE_PRIVATE_KEY: pem,
};
const withCode = { body: JSON.stringify({ appleCode: "one-time" }) };

Deno.test("Apple: after the deletion the code is traded and the token revoked", async () => {
  const r = await run({ userBody: appleUser }, withCode, appleKeys);
  equal([r.status, r.body], [200, '{"deleted":true,"appleRevoked":true}']);
  equal(steps(r.seen).slice(2), [
    `DELETE /auth/v1/admin/users/${id}`,
    "POST /apple/auth/token",
    "POST /apple/auth/revoke",
  ]);
  const [trade, revoke] = r.seen.slice(3).map((s) => new URLSearchParams(s.body));
  equal([trade.get("grant_type"), trade.get("code")], ["authorization_code", "one-time"]);
  equal([revoke.get("token"), revoke.get("token_type_hint")], ["apple-refresh", "refresh_token"]);
  equal(trade.get("client_id"), "com.apps.winka.brainvolve");
  const bytes = (part: string) =>
    Uint8Array.from(atob(part.replace(/-/g, "+").replace(/_/g, "/")), (c) => c.charCodeAt(0));
  const [head, claims, signature] = trade.get("client_secret")!.split(".");
  equal(JSON.parse(atob(head)), { alg: "ES256", kid: "KEY1234567" });
  const { iss, aud, sub, iat, exp } = JSON.parse(new TextDecoder().decode(bytes(claims)));
  equal([iss, aud, sub, exp - iat], ["TEAM123456", "https://appleid.apple.com", "com.apps.winka.brainvolve", 300]);
  equal(
    await crypto.subtle.verify(
      { name: "ECDSA", hash: "SHA-256" },
      pair.publicKey,
      bytes(signature),
      new TextEncoder().encode(`${head}.${claims}`),
    ),
    true,
  );
});
Deno.test("Apple: a key with escaped line breaks works too", async () => {
  const keys = { ...appleKeys, BRAINVOLVE_APPLE_PRIVATE_KEY: pem.replace(/\n/g, "\\n") };
  equal((await run({ userBody: appleUser }, withCode, keys)).body, '{"deleted":true,"appleRevoked":true}');
});
Deno.test("Apple: without key or code, or when Apple refuses, the account is still deleted", async () => {
  const left = [200, '{"deleted":true,"appleRevoked":false}'];
  const cases: [Mock, RequestInit, Record<string, string>, number][] = [
    [{}, withCode, {}, 3],
    [{}, {}, appleKeys, 3],
    [{}, { body: "not json" }, appleKeys, 3],
    [{}, withCode, { ...appleKeys, BRAINVOLVE_APPLE_PRIVATE_KEY: "broken" }, 3],
    [{ trade: 400 }, withCode, appleKeys, 4],
    [{ revoke: 400 }, withCode, appleKeys, 5],
    [{ slow: "/auth/token" }, withCode, appleKeys, 4],
  ];
  for (const [mock, request, keys, calls] of cases) {
    const r = await run({ ...mock, userBody: appleUser }, request, keys);
    equal([r.status, r.body], left);
    equal(r.seen.length, calls);
  }
});
Deno.test("Apple: a Google account never reaches Apple", async () => {
  const r = await run({}, withCode, appleKeys);
  equal([r.body, r.seen.length], ['{"deleted":true}', 3]);
});
Deno.test("browsers: preflight and CORS headers on every answer", async () => {
  const pre = await run({}, { method: "OPTIONS", token: null });
  equal([pre.status, pre.seen.length], [204, 0]);
  for (const r of [pre, await run({}), await run({}, { token: null })]) {
    equal(r.headers.get("access-control-allow-origin"), "*");
  }
  equal((await run({}, { method: "GET" })).status, 405);
});
