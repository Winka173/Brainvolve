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
- Sync push is automatic once signed in; restore is ALWAYS an explicit user
  action so a silent overwrite can never destroy local progress.
- Percentile needs >= 20 samples per game+tier before the client shows it.
- Score events carry only account id + game + tier + share; no content data.

## Follow-ups (not done yet)
- Auto-sync engine: push after sessions complete (debounced), restore flow in
  cloud screen wired to the v18 backup import.
- Score submission hook: submit new history entries since last watermark
  (app_state `scores_watermark`), then percentile line in ResultInsights when
  samples >= 20.
- Google/Apple OAuth (needs store + Supabase provider config).
- Privacy policy update + store data-safety forms (owner).
