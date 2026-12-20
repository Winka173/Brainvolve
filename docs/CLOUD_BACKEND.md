# Cloud backend (Supabase, Miyori pattern)

Optional accounts for backup/sync and score percentiles. The app stays fully
playable offline; SQLite on the device is the source of truth.

## Pieces
- `supabase/migrations/202612200001_brainvolve_cloud.sql` — schema
  `brainvolve_cloud` (no direct access, RPC-only): `progress_snapshots`
  (one backup payload per account + optimistic revision), `score_entries`
  (percentile distributions), public RPCs `brainvolve_sync_push/pull`,
  `brainvolve_submit_scores`, `brainvolve_percentile`,
  `brainvolve_purge_own_data`.
- `supabase/functions/delete-brainvolve-account` — store-required
  self-service deletion (verifies user JWT, purges data, removes auth user).
- `lib/core/cloud/` — config (dart-defines) + `CloudAccount` client.
- `lib/features/cloud/cloud_screen.dart` — email-code sign-in, sync, delete.
  Entry: Settings -> Cloud account (visible only when configured).

## Build flags
```
--dart-define BRAINVOLVE_SUPABASE_URL=https://<project>.supabase.co
--dart-define BRAINVOLVE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
--dart-define BRAINVOLVE_SIGN_IN_METHODS=email
```
Without them the cloud is disabled and nothing in the UI changes.

## Owner deployment steps (owner-only, like Miyori)
1. `supabase login` + create project `cognivia`.
2. `supabase link --project-ref <ref>` then `supabase db push` (runs the migration).
3. `supabase functions deploy delete-brainvolve-account`.
4. Auth: enable email OTP in Supabase dashboard; add redirect URL
   `cognivia://auth/callback` when OAuth arrives.
5. Pass the dart-defines in release builds. Never commit the service key;
   the publishable key is safe to ship (RPC-only schema).

## Design decisions
- Backup runs automatically when the app is hidden (at most every 10 min) and
  from "Back up now". Restore is ALWAYS an explicit user action.
- Optimistic concurrency: the device remembers the last server revision per
  account (app_state `cloud_revision.<user>`). If another device pushed in
  between, the push is refused, automatic backup pauses and the cloud screen
  asks the user to restore (merge) first. Nothing is ever silently overwritten.
- `brainvolve_sync_push` is a single atomic INSERT/UPDATE guarded by the
  expected revision, so concurrent pushes cannot both win.
- Score events: account id + game + tier + share + time only. Sent after each
  successful backup, from a watermark (app_state `scores_watermark`).
- Percentile = share of *players* beaten; each account counts once (its average)
  so one account cannot skew it. Shown only with >= 20 players; nothing offline.
- Rate limit: 8 score batches/minute/account, 50 entries per batch; a bad
  timestamp skips one entry, not the batch; future times are clamped to now.

## Verification status
- Dart side: `test/cloud_sync_test.dart` (8 tests) runs the client against a
  fake server that mirrors the RPC semantics: restart persistence, second
  device conflict -> restore -> push, per-account revisions, corrupt snapshot,
  score watermark, auto-backup throttle and conflict pause.
- SQL side: executed on real Postgres (PGlite 0.6.2, Postgres in WASM; no
  Docker on the dev machine) by `supabase/tests/rpc_check.mjs`, with a small
  stand-in for Supabase's `auth.users`, `auth.uid()` and roles. 18 checks:
  optimistic push/pull and conflicts, per-account isolation, signed-out
  refusal, score validation (bad date/share skipped, future clamped, >50
  refused, 9th batch/min refused without error), per-player percentile,
  anon denied, direct table read/write denied for authenticated, purge.
  Run: `mkdir -p build/sqltest && (cd build/sqltest && npm i @electric-sql/pglite@0.6.2) && PGLITE_DIR=build/sqltest node supabase/tests/rpc_check.mjs`.
  Still worth one run on real Supabase (`npx supabase start` needs Docker).

## Follow-ups (not done yet)
- Google/Apple OAuth (needs store + Supabase provider config).
- Privacy policy update + store data-safety forms (owner).
- Confirm the API gateway accepts ~6 MB request bodies for the largest backups.
