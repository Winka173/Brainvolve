// Calls every RPC of supabase/migrations on a real Postgres as signed-in,
// signed-out and foreign users. Tool setup: see db.mjs.
//
//   node supabase/tests/rpc_check.mjs                # Postgres in WASM
//   PG=embedded node supabase/tests/rpc_check.mjs    # native, with real races
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { as as runAs, openDb } from './db.mjs';

const { db, connect, stop, embedded } = await openDb();
let failures = 0, total = 0;
const check = (name, ok, detail) => {
  total++;
  if (!ok) {
    failures++;
    console.log(`FAIL ${name} ${JSON.stringify(detail) ?? ''}`);
  } else if (process.env.VERBOSE) console.log(`PASS ${name}`);
};
const as = (user, role, sql, params) => runAs(db, user, role, sql, params);
/** The single value, or { error } so that one failing call is one FAIL. */
const one = async (user, sql, params) => {
  try {
    return Object.values((await as(user, 'authenticated', sql, params))[0])[0];
  } catch (e) {
    return { error: e.code, message: String(e.message) };
  }
};
const admin = async (sql, params) => (await db.query(sql, params)).rows;
const id = (n) => `00000000-0000-0000-0000-${String(n).padStart(12, '0')}`;
const [A, B, C, D, E, F] = [1, 2, 3, 4, 5, 6].map(id);
for (let n = 1; n <= 60; n++) await db.query('insert into auth.users values ($1)', [id(n)]);

const push = (user, payload, revision) =>
  one(user, 'select brainvolve_sync_push($1::jsonb, $2::int)', [payload && JSON.stringify(payload), revision]);
const pull = (user) => one(user, 'select brainvolve_sync_pull()');
const submit = (user, entries) =>
  one(user, 'select brainvolve_submit_scores($1::jsonb)', [entries === null ? null : JSON.stringify(entries)]);
const percentile = (user, share, tier = 'all', game = 'PRB02') =>
  one(user, 'select brainvolve_percentile($1, $2, $3::real)', [game, tier, share]);
const freshWindow = () => admin('delete from brainvolve_cloud.submit_windows');
const count = async (user) =>
  (await admin('select count(*)::int n from brainvolve_cloud.score_entries where account_id = $1', [user]))[0].n;
let clock = Date.parse('2026-12-01T00:00:00Z');
const at = () => new Date((clock += 1000)).toISOString();
const score = (share, more = {}) => ({ game: 'PRB02', tier: 'starter', share, playedAt: at(), ...more });

// ---- Sync
check('first push from 0 -> 1', (await push(A, { n: 1 }, 0)) === 1);
check('second push from 0 is a conflict', (await push(A, { n: 2 }, 0)) === null);
check('push from 1 -> 2', (await push(A, { n: 3 }, 1)) === 2);
check('stale push is a conflict', (await push(A, { n: 4 }, 1)) === null);
check('push from a future revision is a conflict', (await push(A, { n: 4 }, 9)) === null);
check('negative revision is a conflict', (await push(A, { n: 4 }, -1)) === null);
check('null revision is a conflict', (await push(A, { n: 4 }, null)) === null);
const pulled = await pull(A);
check('pull returns the last payload', pulled?.revision === 2 && pulled?.payload?.n === 3, pulled);
check('restore, then push on the pulled revision', (await push(A, { n: 5 }, pulled.revision)) === 3);
check('null payload is refused', (await push(A, null, 3))?.error === '23502');
for (const bad of [[], 'text', 7]) check(`payload ${JSON.stringify(bad)} is refused`, (await push(A, bad, 3))?.error === '23514');
check('a payload over the limit is refused', (await push(A, { data: 'x'.repeat(4194304) }, 3))?.error === '23514');
check('a payload just under the limit is stored', (await push(A, { data: 'x'.repeat(4194200) }, 3)) === 4);
check('refused pushes changed nothing before', (await pull(A)).revision === 4);
check('another account sees nothing', (await pull(B)) === null);
check('another account starts at its own revision', (await push(B, { n: 'b' }, 0)) === 1);
check('pushing as B left A alone', (await pull(A)).revision === 4);
check('signed-out push does nothing', (await push(null, {}, 0)) === null);
check('signed-out pull returns nothing', (await pull(null)) === null);

// ---- Scores
check('valid kept, bad share and date skipped', (await submit(A, [
  score(0.9), score(0.8, { playedAt: 'not a date' }), score(1.5), score(-0.1),
  score(0.7, { playedAt: '2999-01-01T00:00:00Z' })])) === 2);
check('future times are clamped to now', (await admin(
  `select count(*)::int n from brainvolve_cloud.score_entries where played_at > now()`))[0].n === 0);
const mixed = [
  ['share 1e400', score(0.5), { ...score(0.5), share: '@1e400' }],
  ['share 1e-400', score(0.5), { ...score(0.5), share: '@-1e-400' }],
  ['share as text', score(0.5, { share: '0.5' })],
  ['share null', score(0.5, { share: null })],
  ['unknown time zone name', score(0.5, { playedAt: '2026-12-01 10:00 Mars/Base' })],
  ['time minus infinity', score(0.5, { playedAt: '-infinity' })],
  ['time in 1970', score(0.5, { playedAt: '1970-01-01T00:00:00Z' })],
  ['game id with an unknown shape', score(0.5, { game: 'WHATEVER' })],
  ['game id in multibyte text', score(0.5, { game: 'ảảảảảảảảảảảảảảảả' })],
  ['tier of 17 letters', score(0.5, { tier: 'a'.repeat(17) })],
  ['reserved tier all', score(0.5, { tier: 'all' })],
  ['missing field', { game: 'PRB02', tier: 'starter', share: 0.5 }],
  ['an entry that is text', 'game'],
  ['an entry that is an array', ['game', 'tier', 'share', 'playedAt']],
  ['an entry that is null', null],
];
for (const [name, ...rest] of mixed) {
  await freshWindow();
  const bad = rest.at(-1);
  const text = JSON.stringify([bad, score(0.4)]).replace(/"@([^"]+)"/, '$1');
  const got = await one(A, 'select brainvolve_submit_scores($1::jsonb)', [text]);
  check(`${name}: skipped, the good entry beside it is kept`, got === 1, got);
}
await freshWindow();
check('entries null refused', (await submit(A, null)) === -1);
check('entries object refused', (await submit(A, {})) === -1);
check('entries text refused', (await submit(A, 'x')) === -1);
check('51 entries refused', (await submit(A, Array.from({ length: 51 }, () => score(0.5)))) === -1);
check('50 entries accepted', (await submit(A, Array.from({ length: 50 }, () => score(0.5)))) === 50);
check('empty batch accepted', (await submit(A, [])) === 0);
check('signed-out submit refused', (await submit(null, [score(0.5)])) === -1);

// Every id and tier name in the app's own source goes through.
const ids = new Set(), tiers = new Set();
for (const file of readdirSync('lib/games', { recursive: true })) {
  if (!file.endsWith('.dart')) continue;
  const source = readFileSync(join('lib/games', file), 'utf8');
  for (const m of source.matchAll(/gameId\s*=\s*'([^']+)'/g)) ids.add(m[1]);
  for (const m of source.matchAll(/enum \w+Tier\b[^{]*\{([^;}]*)/g)) {
    for (const t of m[1].matchAll(/^\s*([a-z]\w*)\s*[(,]/gm)) tiers.add(t[1]);
  }
}
check('the catalogue has 185 games and 3 tiers', ids.size === 185 && tiers.size === 3, [ids.size, [...tiers]]);
const all = [...ids].flatMap((game) => [...tiers].map((tier, i) => score(i / 2, { game, tier })));
let taken = 0;
for (let i = 0; i < all.length; i += 50) {
  await freshWindow();
  taken += await submit(E, all.slice(i, i + 50));
}
check('all games and tiers are accepted', taken === all.length && taken === 555, [taken, all.length]);

const batch = [score(0.1), score(0.2)];
await freshWindow();
await submit(C, batch);
check('the same batch again adds nothing', (await submit(C, batch)) === 0 && (await count(C)) === 2, await count(C));
check('the same sessions from another account count there', (await submit(D, batch)) === 2);

await freshWindow();
const zoned = '2026-12-05T08:00:00+07:00', utc = '2026-12-05T01:00:00Z';
await submit(E, [score(0.3, { playedAt: zoned })]);
check('one moment in two time zones is one session', (await submit(E, [score(0.3, { playedAt: utc })])) === 0);

await freshWindow();
const answers = [];
for (let i = 0; i < 10; i++) answers.push(await submit(B, [score(0.2)]));
check('eight batches a minute, then "wait" (-2)', answers.join() === '1,1,1,1,1,1,1,1,-2,-2', answers);
await admin(`update brainvolve_cloud.submit_windows set window_started = now() - interval '61 seconds'`);
check('a minute later the account may submit again', (await submit(B, [score(0.2)])) === 1);

for (let i = 0; i < 45; i++) {
  if (i % 8 === 0) await freshWindow();
  await submit(F, Array.from({ length: 50 }, () => score(0.99)));
}
check('spam: at most 2,000 rows stay per account', (await count(F)) === 2000, await count(F));
check('spam: the newest rows are the ones kept', (await admin(
  `select max(played_at) = $2::timestamptz ok from brainvolve_cloud.score_entries where account_id = $1`, [F, new Date(clock).toISOString()]))[0].ok);

// ---- Percentile
await admin('delete from brainvolve_cloud.score_entries');
await freshWindow();
check('unknown game: no players, no number', JSON.stringify(await percentile(A, 0.5, 'all', 'XXX99')) === '{"beats":null,"samples":0}');
for (let n = 10; n < 29; n++) await submit(id(n), [score((n - 10) / 20), score((n - 10) / 20)]);
let p = await percentile(A, 0.5);
check('19 players are reported as 19 (the app hides it)', p?.samples === 19, p);
await submit(id(29), [score(0.95, { tier: 'advanced' })]);
p = await percentile(A, 0.5);
check('20 players, 10 below 0.5', p?.samples === 20 && Math.abs(p.beats - 0.5) < 1e-6, p);
check('a tie is not a win', Math.abs((await percentile(A, 0.45)).beats - 0.45) < 1e-6, await percentile(A, 0.45));
p = await percentile(A, 0.5, 'advanced');
check('one tier only', p?.samples === 1 && p.beats === 0, p);
p = await percentile(A, 1);
check('the best score beats everybody else', p?.beats === 1, p);
await submit(A, Array.from({ length: 50 }, () => score(0)));
p = await percentile(A, 0.5);
check('own sessions are left out of the comparison', p?.samples === 20 && Math.abs(p.beats - 0.5) < 1e-6, p);
await submit(id(30), Array.from({ length: 50 }, () => score(1)));
p = await percentile(A, 0.5);
check('fifty sessions of one player count once', p?.samples === 21, p);
await admin('delete from brainvolve_cloud.score_entries');
await freshWindow();
for (let n = 10; n < 20; n++) await submit(id(n), Array.from({ length: n - 8 }, () => score(0.7)));
p = await percentile(A, 0.7);
check('equal averages over different counts tie', p?.beats === 0, p);
for (const bad of [null, 'NaN', -1, 2]) {
  p = await percentile(A, bad);
  check(`share ${bad} gives no number`, p?.beats === null && p?.samples === 0, p);
}

// ---- Access
const denied = async (role, sql, user = A) => {
  try {
    await as(user, role, sql);
    return false;
  } catch (e) {
    return /permission denied/i.test(String(e.message));
  }
};
const rpcs = [
  `brainvolve_sync_push('{}', 0)`, 'brainvolve_sync_pull()', `brainvolve_submit_scores('[]')`,
  `brainvolve_percentile('PRB02', 'all', 0.5)`, 'brainvolve_purge_own_data()',
];
for (const rpc of rpcs) check(`anon cannot call ${rpc}`, await denied('anon', `select ${rpc}`, null));
const publicFunctions = (await admin(`select proname, prosecdef, proconfig from pg_proc where pronamespace = 'public'::regnamespace and proname like 'brainvolve%'`));
check('no other public function exists', publicFunctions.length === rpcs.length + 1, publicFunctions.map((f) => f.proname));
check('every function has an empty search_path', publicFunctions.every((f) => String(f.proconfig) === 'search_path=""'), publicFunctions);
check('only the keep-alive is no definer function', publicFunctions.filter((f) => !f.prosecdef).map((f) => f.proname).join() === 'brainvolve_ping', publicFunctions);
check('the keep-alive answers without an account', (await as(null, 'anon', 'select public.brainvolve_ping() as t'))[0]?.t != null);
for (const table of ['progress_snapshots', 'score_entries', 'submit_windows']) {
  for (const role of ['anon', 'authenticated']) {
    check(`${role} cannot read ${table}`, await denied(role, `select * from brainvolve_cloud.${table}`));
    check(`${role} cannot delete from ${table}`, await denied(role, `delete from brainvolve_cloud.${table}`));
  }
  check(`${table} has row level security`, (await admin(`select relrowsecurity r from pg_class where oid = 'brainvolve_cloud.${table}'::regclass`))[0].r);
}
check('authenticated cannot write tables', await denied('authenticated', `insert into brainvolve_cloud.score_entries (account_id, game, tier, share, played_at) values ('${A}', 'PRB02', 'x', 0.5, now())`));

// ---- Deletion
const rows = async (user) => (await admin(`select
  (select count(*) from brainvolve_cloud.progress_snapshots where account_id = $1)::int s,
  (select count(*) from brainvolve_cloud.score_entries where account_id = $1)::int e,
  (select count(*) from brainvolve_cloud.submit_windows where account_id = $1)::int w`, [user]))[0];
await freshWindow();
await submit(A, [score(0.5)]);
await submit(B, [score(0.5)]);
let before = await rows(A);
check('A has rows in every table', before.s > 0 && before.e > 0 && before.w > 0, before);
const otherBefore = JSON.stringify(await rows(B));
await one(A, 'select brainvolve_purge_own_data()::text');
check('purge empties every table for A', JSON.stringify(await rows(A)) === '{"s":0,"e":0,"w":0}', await rows(A));
check('purge leaves B alone', JSON.stringify(await rows(B)) === otherBefore);
check('purge twice is fine', (await one(A, 'select brainvolve_purge_own_data()::text')) === '');
await one(null, 'select brainvolve_purge_own_data()::text');
check('signed-out purge deletes nothing', JSON.stringify(await rows(B)) === otherBefore);
check('a purged account can start again', (await push(A, { n: 1 }, 0)) === 1);
await admin('delete from auth.users where id = $1', [B]);
check('deleting the auth user removes every row', JSON.stringify(await rows(B)) === '{"s":0,"e":0,"w":0}', await rows(B));
check('a deleted user with a live token cannot write', (await push(B, {}, 0))?.error === '23503');

// ---- Races, only with several real connections
if (embedded) {
  const other = await connect();
  const signIn = async (c, user) => {
    await c.query(`select set_config('request.jwt.claim.sub', $1, false)`, [user]);
    await c.exec('set role authenticated');
  };
  const race = async (user, sql) => {
    await signIn(db, user);
    await signIn(other, user);
    await db.exec('begin');
    const first = Object.values((await db.query(sql)).rows[0])[0];
    let done = false;
    const waiting = other.query(sql).then((r) => ((done = true), Object.values(r.rows[0])[0]));
    await new Promise((r) => setTimeout(r, 300));
    const blocked = !done;
    await db.exec('commit');
    const second = await waiting;
    await db.exec('reset role');
    await other.exec('reset role');
    return { first, second, blocked };
  };
  let r = await race(C, `select brainvolve_sync_push('{"d":1}', 0)`);
  check('two first pushes at once: one wins, one conflicts', r.first === 1 && r.second === null && r.blocked, r);
  r = await race(C, `select brainvolve_sync_push('{"d":2}', 1)`);
  check('two updates at once: one wins, one conflicts', r.first === 2 && r.second === null && r.blocked, r);
  await freshWindow();
  r = await race(C, `select brainvolve_submit_scores('[{"game":"PRB02","tier":"starter","share":0.5,"playedAt":"2026-12-09T00:00:00Z"}]')`);
  check('the same session from two devices at once is stored once', r.first === 1 && r.second === 0, r);
  check('both batches were counted', (await admin('select batches from brainvolve_cloud.submit_windows where account_id = $1', [C]))[0].batches === 2);
}

console.log(`${embedded ? 'native' : 'wasm'} Postgres: ${total - failures}/${total} checks passed`);
await stop();
process.exit(failures ? 1 : 0);
