# Cloud backend (Supabase, Miyori pattern)

Optional accounts for backup/sync and score percentiles. The app stays fully
playable offline; SQLite on the device is the source of truth.

Status 2026-12-22: written and tested locally, **not deployed** as far as the
repo shows. Test evidence and limits: `CLOUD_TEST_REPORT_2026-12-22.md`.

## Pieces
- `supabase/migrations/202612200001_brainvolve_cloud.sql`: schema
  `brainvolve_cloud` (no direct access, RPC-only): `progress_snapshots`,
  `score_entries`, `submit_windows`; public RPCs `brainvolve_sync_push/pull`,
  `brainvolve_submit_scores`, `brainvolve_percentile`,
  `brainvolve_purge_own_data`.
- `supabase/migrations/202612220001_brainvolve_cloud_hardening.sql`: fixes to
  the first one (see the report). Always apply both.
- `supabase/functions/delete-brainvolve-account`: store-required self-service
  deletion (`handler.ts` is the logic, `index.ts` only serves it).
- `supabase/templates/email-code.html`: the sign-in mail, a code and no link.
- `lib/core/cloud/`: config (dart-defines), `CloudAccount`, `CloudSync`.
- `lib/features/cloud/cloud_screen.dart`: email-code sign-in, backup, restore,
  delete. Entry: Settings > Cloud account.

## Build flags
```
--dart-define BRAINVOLVE_SUPABASE_URL=https://<project-ref>.supabase.co
--dart-define BRAINVOLVE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```
Pass both or neither. Without them `brainvolveCloudConfigured` is a constant
`false` and the compiler removes the account screen, the client calls and the
percentile line, so an iOS build has no dormant feature.

## Owner checklist (30 minutes, once)
1. supabase.com: New project, name `brainvolve`, plan Free, region Southeast
   Asia (Singapore), Postgres 17. Free allows 2 active projects per account and
   Miyori uses one.
2. On this PC, in the repo: `npx supabase login`, then
   `npx supabase link --project-ref <ref>`.
3. `npx supabase migration list` should show nothing applied remotely, then
   `npx supabase db push`. It applies both migrations.
4. `npx supabase functions deploy delete-brainvolve-account`. No secret to
   set: Supabase provides the URL and keys to the function.
5. Create a free mail account (Brevo: about 300 mails a day, Resend: about 100;
   check their current pricing) and verify the winka.top domain with the DNS
   records it shows. Dashboard > Authentication > Emails > SMTP Settings:
   enable, sender `no-reply@winka.top`, sender name `Brainvolve`, host, port,
   user and password from the provider. **Without this only members of the
   Supabase team get a code, 2 an hour.**
6. The remaining settings, either `npx supabase config diff` and then
   `npx supabase config push`, or by hand:

   | Dashboard | Value |
   |---|---|
   | Authentication > Sign In / Providers > Allow new users to sign up | on |
   | ... > Anonymous sign-ins | off |
   | ... > Email | on, Confirm email on |
   | ... > Email > Email OTP expiration | 600 seconds |
   | ... > Email > Email OTP length | 6 |
   | Authentication > Emails > Templates > **Confirm sign up** | subject `Your Brainvolve sign-in code`, body = `supabase/templates/email-code.html` |
   | Authentication > Emails > Templates > **Magic link or OTP** | the same |
   | Authentication > URL Configuration > Site URL | `https://winka.top` |
   | Authentication > URL Configuration > Redirect URLs | empty |
   | Authentication > Rate Limits > emails sent | 30 an hour to start; never above the mail provider's own limit |
   | Authentication > Rate Limits > the others | leave the defaults |
   | Project Settings > Data API > Exposed schemas | `public` only, never `brainvolve_cloud` |
   | Edge Functions > delete-brainvolve-account > Verify JWT | on |

7. Settings > API Keys: copy the **publishable** key (`sb_publishable_...`) and
   the project URL into the two build flags. Never the secret key.
8. Before shipping a build with the flags: privacy policy and Data safety /
   App Privacy (email address, game progress, scores), the listing lines
   "no account" and "your progress stays on this device", and the App Review
   notes (Settings > Cloud account, plus a way for the reviewer to get a code).
9. With that build: sign in with an address outside the Supabase team, back up,
   restore on a second device, delete the account.

A Free project pauses after about 7 days without database activity and must be
resumed in the dashboard. Playing is not affected; backup and sign-in fail
until then. Free has no database backups either.

## Design decisions
- Backup runs automatically when the app is hidden (at most every 10 min, and
  only when progress changed) and from "Back up now". Restore is ALWAYS an
  explicit user action.
- Payload: the ordinary backup file, or the parts of a split backup, each
  gzipped and base64-encoded, plus which sessions were played in kids mode.
  Client limit 4 MiB less 256 bytes, server limit 4 MiB.
- Optimistic concurrency: the device remembers the last server revision per
  account (app_state `cloud_revision.<user>`). If another device pushed in
  between, the push is refused, automatic backup pauses and the cloud screen
  asks the user to restore (merge) first. Nothing is ever silently overwritten.
- A refused push is resolved without the user in two cases only: the server's
  copy is this device's own upload whose answer never arrived (fingerprint in
  `cloud_unconfirmed.<user>`), or the server has no copy at all.
- Score events: account id + game + tier + share + time only. Sent after each
  backup, oldest first, from a watermark that moves only past accepted batches.
  One session counts once (account, game, time); the newest 2,000 are kept.
- Percentile = share of *other players* beaten; each account counts once (its
  average). Shown only with >= 20 other players and above 0%.
- `brainvolve_submit_scores` returns the number stored, -1 refused, -2 wait:
  8 batches a minute per account, 50 entries a batch. A bad entry is skipped,
  not the batch; future times are clamped to now.

## Local tests
```
mkdir -p build/sqltest && cd build/sqltest && npm init -y
npm i @electric-sql/pglite@0.6.2 embedded-postgres@17.12.0-beta.19 pg deno
cd ../..
node supabase/tests/rpc_check.mjs                  # SQL, Postgres in WASM
PG=embedded node supabase/tests/rpc_check.mjs      # SQL, native, with races
D=build/sqltest/node_modules/.bin/deno
$D test --allow-net --allow-env supabase/tests/delete_account_test.ts
$D run -A supabase/tests/local_stack.mjs           # app client + SQL + function
flutter test test/cloud_sync_test.dart test/cloud_account_test.dart
```

## Follow-ups (not done yet)
- Google/Apple sign-in (needs store + Supabase provider config and a registered
  URL scheme; none is registered today).
