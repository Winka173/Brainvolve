// Runs the real app client against the real SQL and the real delete function:
// a small HTTP front for what Supabase puts between them (sign-in service,
// REST rpc endpoint, functions endpoint), then the Dart test.
//
//   build/sqltest/node_modules/.bin/deno run -A supabase/tests/local_stack.mjs
// (Deno because it runs the function's TypeScript as is; setup: see db.mjs)
//
// Not covered: the hosted gateway itself (body limits, key checks) and the
// real sign-in pages of Google and Apple.
import { spawn } from 'node:child_process';
import { createHash, randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { handle } from '../functions/delete-brainvolve-account/handler.ts';
import { as, openDb } from './db.mjs';

const { db, stop } = await openDb();

// The one address in supabase/config.toml that may receive a code.
const allowed = JSON.parse(
  readFileSync('supabase/config.toml', 'utf8').match(
    /^additional_redirect_urls = (.*)$/m,
  )[1],
);
const codes = new Map(); // one-time code -> { email, challenge }
const users = new Map(); // email -> id
const refreshTokens = new Map(); // refresh token -> { email, signedInAt }
const shortened = new Set(); // addresses that already got a short session
const b64 = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
const jwt = (id, seconds, signedInAt) =>
  [
    { alg: 'HS256', typ: 'JWT' },
    {
      sub: id,
      role: 'authenticated',
      jti: randomUUID(),
      amr: [{ method: 'oauth', timestamp: signedInAt }],
      exp: Math.floor(Date.now() / 1000) + seconds,
    },
    'local',
  ]
    .map(b64)
    .join('.');
const claims = (request) => {
  try {
    const token = request.headers.authorization.replace('Bearer ', '');
    const value = JSON.parse(Buffer.from(token.split('.')[1], 'base64url'));
    return value.exp * 1000 > Date.now() ? value : null;
  } catch {
    return null;
  }
};
const userJson = (email) => ({
  id: users.get(email),
  aud: 'authenticated',
  role: 'authenticated',
  email,
  app_metadata: { provider: 'google', providers: ['google'] },
  user_metadata: {},
  created_at: new Date().toISOString(),
});
const session = (email, signedInAt) => {
  const refresh = randomUUID();
  refreshTokens.set(refresh, { email, signedInAt });
  // The first session of an address starting with "short" expires at once.
  const short = email.startsWith('short') && !shortened.has(email);
  shortened.add(email);
  const seconds = short ? 1 : 3600;
  return {
    access_token: jwt(users.get(email), seconds, signedInAt),
    token_type: 'bearer',
    expires_in: seconds,
    refresh_token: refresh,
    user: userJson(email),
  };
};

// PostgREST binds the JSON fields to the function's own argument names.
const signatures = Object.fromEntries(
  (
    await db.query(
      "select p.proname, p.prorettype::regtype::text as returns, " +
        "coalesce(p.proargnames, '{}') as names, " +
        'array(select t::regtype::text from unnest(p.proargtypes::oid[]) t) as types ' +
        "from pg_proc p where pronamespace = 'public'::regnamespace " +
        "and proname like 'brainvolve%'",
    )
  ).rows.map((row) => [row.proname, row]),
);
let queue = Promise.resolve();
const rpc = (name, body, user) => {
  const { names, types, returns } = signatures[name];
  const given = Object.keys(body ?? {});
  if (given.length !== names.length || given.some((g) => !names.includes(g))) {
    return { status: 404, body: { code: 'PGRST202', message: name } };
  }
  const args = names
    .map((n, i) => `${n} => $${i + 1}::${types[i]}`)
    .join(', ');
  const values = names.map((n, i) =>
    types[i] === 'jsonb' && body[n] !== null ? JSON.stringify(body[n]) : body[n],
  );
  const work = queue.then(async () => {
    try {
      const rows = await as(
        db,
        user?.sub,
        user ? 'authenticated' : 'anon',
        `select public.${name}(${args}) as r`,
        values,
      );
      return returns === 'void'
        ? { status: 204 }
        : { status: 200, body: rows[0].r };
    } catch (e) {
      return {
        status: e.code === '42501' ? 401 : 400,
        body: { code: e.code, message: e.message },
      };
    }
  });
  queue = work;
  return work;
};

const server = createServer(async (request, response) => {
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  const text = Buffer.concat(chunks).toString();
  const { pathname, searchParams } = new URL(request.url, 'http://local');
  const send = (status, body) => {
    response.writeHead(status, { 'content-type': 'application/json' });
    response.end(status === 204 ? undefined : JSON.stringify(body ?? null));
  };
  const user = claims(request);
  if (pathname.startsWith('/rest/v1/rpc/')) {
    const body = text ? JSON.parse(text) : {};
    const result = await rpc(pathname.slice(13), body, user);
    return send(result.status, result.body);
  }
  if (pathname.startsWith('/functions/v1/')) {
    if (!user) return send(401, { message: 'Invalid JWT' }); // verify_jwt
    const answer = await handle(
      new Request('http://local/', {
        method: request.method,
        headers: { authorization: request.headers.authorization },
      }),
    );
    return send(answer.status, await answer.json());
  }
  const body = text ? JSON.parse(text) : {};
  if (pathname === '/auth/v1/authorize') {
    // The provider's page; the test names the account it "taps".
    const to = searchParams.get('redirect_to');
    if (!allowed.includes(to)) return send(400, { msg: 'redirect refused' });
    const email = searchParams.get('login');
    const back = new URLSearchParams();
    if (!email) back.set('error', 'access_denied');
    else {
      const once = randomUUID();
      codes.set(once, { email, challenge: searchParams.get('code_challenge') });
      back.set('code', once);
      if (!users.has(email)) {
        users.set(email, randomUUID());
        await db.query('insert into auth.users values ($1, $2)', [
          users.get(email),
          email,
        ]);
      }
    }
    response.writeHead(302, { location: `${to}?${back}` });
    return response.end();
  }
  if (pathname === '/auth/v1/token') {
    const now = Math.floor(Date.now() / 1000);
    if (searchParams.get('grant_type') === 'pkce') {
      const found = codes.get(body.auth_code);
      codes.delete(body.auth_code);
      const challenge = createHash('sha256')
        .update(body.code_verifier ?? '')
        .digest('base64url');
      if (found?.challenge !== challenge) {
        return send(400, { code: 400, error_code: 'bad_code_verifier' });
      }
      // An address starting with "old" signed in an hour ago, once.
      const old = found.email.startsWith('old') && !shortened.has(found.email);
      return send(200, session(found.email, old ? now - 3600 : now));
    }
    const kept = refreshTokens.get(body.refresh_token);
    return kept
      ? send(200, session(kept.email, kept.signedInAt))
      : send(400, { code: 400, error_code: 'refresh_token_not_found' });
  }
  if (pathname === '/auth/v1/user') {
    if (!user) return send(401, { error_code: 'bad_jwt' });
    const email = [...users].find(([, id]) => id === user.sub)?.[0];
    return email
      ? send(200, userJson(email))
      : send(403, { code: 403, error_code: 'user_not_found' });
  }
  if (pathname === '/auth/v1/logout') return send(204);
  const removed = pathname.split('/auth/v1/admin/users/')[1];
  if (removed && request.method === 'DELETE') {
    if (request.headers.apikey !== 'sb_secret_local') return send(401, {});
    const email = [...users].find(([, id]) => id === removed)?.[0];
    if (!email) return send(404, {});
    users.delete(email);
    await db.query('delete from auth.users where id = $1', [removed]);
    return send(200, {});
  }
  return send(404, { message: pathname });
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const url = `http://127.0.0.1:${server.address().port}`;
Deno.env.set('SUPABASE_URL', url);
Deno.env.set('SUPABASE_SECRET_KEYS', '{"default":"sb_secret_local"}');
Deno.env.set('SUPABASE_PUBLISHABLE_KEYS', '{"default":"sb_publishable_local"}');
const test = spawn(
  'flutter test --no-pub --concurrency=2 test/cloud_local_stack_test.dart',
  {
    shell: true,
    stdio: 'inherit',
    env: { ...process.env, BRAINVOLVE_LOCAL_STACK: url },
  },
);
test.on('exit', async (status) => {
  server.close();
  await stop();
  process.exit(status ?? 1);
});
