// Executes supabase/migrations/*brainvolve_cloud.sql on real Postgres
// (PGlite, Postgres compiled to WASM) with a minimal stand-in for Supabase's
// auth schema and roles, then calls every RPC as signed-in users.
//
// Run (no Docker needed):
//   mkdir -p build/sqltest && cd build/sqltest && npm i @electric-sql/pglite@0.6.2
//   PGLITE_DIR=build/sqltest node supabase/tests/rpc_check.mjs
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { resolve } from 'node:path';

const dir = resolve(process.env.PGLITE_DIR ?? 'build/sqltest');
const { PGlite } = await import(
  pathToFileURL(resolve(dir, 'node_modules/@electric-sql/pglite/dist/index.js')).href
);
const db = new PGlite();
let failures = 0;
const check = (name, ok, detail = '') => {
  console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${ok ? '' : ` ${detail}`}`);
  if (!ok) failures++;
};

// Supabase stand-ins: roles, auth.users and auth.uid() from the JWT claim.
await db.exec(`
  create role anon; create role authenticated; create role service_role;
  create schema auth;
  create table auth.users (id uuid primary key);
  create function auth.uid() returns uuid language sql stable as
    $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
  grant usage on schema auth to anon, authenticated;
  grant execute on function auth.uid() to anon, authenticated;
`);
const migration = readFileSync(
  'supabase/migrations/202612200001_brainvolve_cloud.sql',
  'utf8',
).replace(/create extension if not exists pgcrypto[^;]*;/, '-- pgcrypto unused');
await db.exec(migration);
check('migration applies', true);

const A = '00000000-0000-0000-0000-00000000000a';
const B = '00000000-0000-0000-0000-00000000000b';
await db.exec(`insert into auth.users values ('${A}'), ('${B}')`);

async function as(user, role, sql, params = []) {
  await db.exec(`reset role; select set_config('request.jwt.claim.sub', '${user ?? ''}', false)`);
  await db.exec(`set role ${role}`);
  try {
    return (await db.query(sql, params)).rows;
  } finally {
    await db.exec('reset role');
  }
}
const one = async (user, sql, params) =>
  Object.values((await as(user, 'authenticated', sql, params))[0])[0];

// Sync: optimistic revisions.
check('first push from 0 -> 1', (await one(A, `select brainvolve_sync_push($1::jsonb, 0)`, ['{"kind":"x","n":1}'])) === 1);
check('second push from 0 is a conflict', (await one(A, `select brainvolve_sync_push($1::jsonb, 0)`, ['{"n":2}'])) === null);
check('push from 1 -> 2', (await one(A, `select brainvolve_sync_push($1::jsonb, 1)`, ['{"n":3}'])) === 2);
check('stale push from 1 is a conflict', (await one(A, `select brainvolve_sync_push($1::jsonb, 1)`, ['{"n":4}'])) === null);
const pulled = await one(A, `select brainvolve_sync_pull()`);
check('pull returns revision 2 and the last payload', pulled?.revision === 2 && pulled?.payload?.n === 3, JSON.stringify(pulled));
check('another account sees nothing', (await one(B, `select brainvolve_sync_pull()`)) === null);
check('signed out push is refused', (await one(null, `select brainvolve_sync_push($1::jsonb, 0)`, ['{}'])) === null);

// Scores: validation, clamping, rate limit.
const now = new Date().toISOString();
const entries = [
  { game: 'PRB02', tier: 'starter', share: 0.9, playedAt: now },
  { game: 'PRB02', tier: 'starter', share: 0.8, playedAt: 'not a date' },
  { game: 'PRB02', tier: 'starter', share: 1.5, playedAt: now },
  { game: 'PRB02', tier: 'starter', share: 0.7, playedAt: '2999-01-01T00:00:00Z' },
];
check('valid entries kept, bad date and share skipped', (await one(A, `select brainvolve_submit_scores($1::jsonb)`, [JSON.stringify(entries)])) === 2);
const future = await as(null, 'postgres', `select count(*)::int as n from brainvolve_cloud.score_entries where played_at > now() + interval '1 minute'`).catch(() => null);
check('future times clamped to now', future !== null && future[0].n === 0, JSON.stringify(future));
const big = Array.from({ length: 51 }, () => entries[0]);
check('more than 50 entries refused', (await one(A, `select brainvolve_submit_scores($1::jsonb)`, [JSON.stringify(big)])) === -1);
let last;
for (let i = 0; i < 9; i++) {
  last = await one(B, `select brainvolve_submit_scores($1::jsonb)`, [JSON.stringify([{ game: 'PRB02', tier: 'starter', share: 0.2, playedAt: now }])]);
}
check('ninth batch in a minute is refused without an error', last === 0, String(last));

// Percentile: each account counts once.
const p = await one(A, `select brainvolve_percentile('PRB02', 'all', 0.5)`);
check('percentile counts players, not sessions', p?.samples === 2 && Math.abs(p?.beats - 0.5) < 1e-6, JSON.stringify(p));

// Access control.
const denied = async (role, sql) => {
  try {
    await as(A, role, sql);
    return false;
  } catch (e) {
    return /permission denied/i.test(String(e.message));
  }
};
check('anon cannot call RPCs', await denied('anon', `select brainvolve_sync_pull()`));
check('authenticated cannot read tables directly', await denied('authenticated', `select * from brainvolve_cloud.progress_snapshots`));
check('authenticated cannot write tables directly', await denied('authenticated', `insert into brainvolve_cloud.score_entries (account_id, game, tier, share, played_at) values ('${A}', 'x', 'y', 0.5, now())`));

// Deletion.
await one(A, `select brainvolve_purge_own_data()::text`);
check('purge removes own snapshot', (await one(A, `select brainvolve_sync_pull()`)) === null);
const pAfter = await one(B, `select brainvolve_percentile('PRB02', 'all', 0.5)`);
check('purge removes own scores only', pAfter?.samples === 1, JSON.stringify(pAfter));

console.log(failures ? `${failures} FAILED` : 'ALL PASSED');
process.exit(failures ? 1 : 0);
