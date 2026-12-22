// A Postgres with the app's migrations and small stand-ins for what Supabase
// provides (roles, auth.users, auth.uid(), its default grants on public).
//
//   PG=pglite    Postgres in WebAssembly, one connection (default)
//   PG=embedded  the native Postgres server, several connections (races)
//
// Tools live outside the repo's tracked files:
//   mkdir -p build/sqltest && cd build/sqltest && npm init -y &&
//   npm i @electric-sql/pglite@0.6.2 embedded-postgres@17.12.0-beta.19 pg deno
import { mkdtempSync, readdirSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';

const tools = resolve(process.env.PGLITE_DIR ?? 'build/sqltest');
const need = createRequire(join(tools, 'index.js'));
const load = async (path) =>
  import(pathToFileURL(join(tools, 'node_modules', path)).href);

export async function openDb() {
  const embedded = process.env.PG === 'embedded';
  let connect, stop;
  if (embedded) {
    const { default: EmbeddedPostgres } = await load(
      'embedded-postgres/dist/index.js',
    );
    const folder = mkdtempSync(join(tmpdir(), 'brainvolve-pg-'));
    const port = 55000 + Math.floor(Math.random() * 5000);
    const server = new EmbeddedPostgres({
      databaseDir: folder, port, user: 'postgres', password: 'local',
      persistent: false, onLog() {}, onError() {},
      initdbFlags: ['--encoding=UTF8', '--locale=C'],
    });
    await server.initialise();
    await server.start();
    const { Client } = need('pg');
    const open = [];
    connect = async () => {
      const client = new Client({ port, user: 'postgres', password: 'local', host: '127.0.0.1', database: 'postgres' });
      await client.connect();
      open.push(client);
      return {
        exec: (sql) => client.query(sql),
        query: (sql, params) => client.query(sql, params),
      };
    };
    stop = async () => {
      for (const client of open) await client.end();
      await server.stop();
      rmSync(folder, { recursive: true, force: true });
    };
  } else {
    const { PGlite } = await load('@electric-sql/pglite/dist/index.js');
    const lite = new PGlite();
    connect = async () => lite;
    stop = () => lite.close();
  }
  const db = await connect();
  await db.exec(`
    create role anon; create role authenticated; create role service_role;
    create schema auth;
    create table auth.users (id uuid primary key, email text);
    create function auth.uid() returns uuid language sql stable as
      $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
    grant usage on schema auth, public to anon, authenticated, service_role;
    grant execute on function auth.uid() to anon, authenticated;
    -- What a hosted project does: new functions are callable by everyone.
    alter default privileges in schema public
      grant all on functions to anon, authenticated, service_role;
  `);
  const files = readdirSync('supabase/migrations').filter((f) => f.endsWith('.sql')).sort();
  // FIRST_ONLY=1 shows which checks fail without the later migrations.
  for (const file of process.env.FIRST_ONLY ? files.slice(0, 1) : files) {
    await db.exec(
      readFileSync(`supabase/migrations/${file}`, 'utf8').replace(
        /create extension if not exists pgcrypto[^;]*;/, ''),
    );
  }
  return { db, connect, stop, embedded, files };
}

/** Runs one statement as a signed-in user (or signed out when user is null). */
export async function as(db, user, role, sql, params = []) {
  await db.exec('reset role');
  await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [user ?? '']);
  await db.exec(`set role ${role}`);
  try {
    return (await db.query(sql, params)).rows;
  } finally {
    await db.exec('reset role');
  }
}
