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
type Seen = { path: string; method: string; headers: Headers };
type Mock = { user?: number; userBody?: object; purge?: number; del?: number; slow?: string };

async function run(
  mock: Mock,
  request: RequestInit & { token?: string | null } = {},
  keys: Record<string, string> = {},
) {
  const seen: Seen[] = [];
  const server = Deno.serve({ port: 0, onListen() {} }, async (r) => {
    const path = new URL(r.url).pathname;
    seen.push({ path, method: r.method, headers: r.headers });
    await r.text();
    if (mock.slow && path.includes(mock.slow)) {
      await new Promise((done) => setTimeout(done, 400));
    }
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
Deno.test("browsers: preflight and CORS headers on every answer", async () => {
  const pre = await run({}, { method: "OPTIONS", token: null });
  equal([pre.status, pre.seen.length], [204, 0]);
  for (const r of [pre, await run({}), await run({}, { token: null })]) {
    equal(r.headers.get("access-control-allow-origin"), "*");
  }
  equal((await run({}, { method: "GET" })).status, 405);
});
