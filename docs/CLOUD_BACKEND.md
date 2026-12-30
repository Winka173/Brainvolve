# Cloud backend (Supabase, Miyori pattern)

Optional accounts for backup/sync and score percentiles. The app stays fully
playable offline; SQLite on the device is the source of truth.

Owner decisions, 2026-12-22: the first release ships with the cloud on, set up
like Miyori (Supabase Free, sign-in with Google, on iOS also Apple, no mail
server and so no email codes), and the store id is `com.apps.winka.brainvolve`.
Apple sign-in is native, so no client secret has to be renewed.
Status: code and local tests done, hosted project set up 2026-12-23, not yet
tried with a real account.

Hosted: Supabase project `brainvolve`, ref `tnkmqmvotgaxzgwpeass` (Free,
Singapore); Google Cloud project `brainvolve-winka`, id
`tactical-orbit-518519-c2`, sign-in screen in production; both keep-alive
secrets are in GitHub. Database password and Google client:
`~/.secrets/brainvolve-supabase-db.txt`, `~/.secrets/brainvolve-google-oauth.env`.

## Pieces
- `supabase/migrations/`: apply all three. `…200001` schema `brainvolve_cloud`
  (no direct access, RPC-only) with `progress_snapshots`, `score_entries`,
  `submit_windows` and the RPCs `brainvolve_sync_push/pull`,
  `brainvolve_submit_scores`, `brainvolve_percentile`,
  `brainvolve_purge_own_data`; `…220001` fixes to it (see
  `CLOUD_TEST_REPORT_2026-12-22.md`); `…220002` `brainvolve_ping`, the only
  function that answers without an account.
- `supabase/functions/delete-brainvolve-account`: store-required self-service
  deletion (`handler.ts` is the logic, `index.ts` only serves it).
- `.github/workflows/supabase-keepalive.yml`: one query every second day, so
  that the Free project does not pause.
- `lib/core/cloud/`: config, `CloudAccount`, `CloudSync`, session storage.
- `lib/features/cloud/cloud_screen.dart`: sign-in, backup, restore, delete.
  Entry: Settings > Cloud account.

The account feature is offered on Android and iOS, the platforms the app ships
on. Windows and Web builds never show it, even with the build values.

## Exact values
| What | Value |
|---|---|
| Android package, iOS bundle id | `com.apps.winka.brainvolve` (tests `….RunnerTests`) |
| App link scheme | `brainvolve`, registered in AndroidManifest.xml and Info.plist |
| Supabase redirect URL (allow-list) | `brainvolve://auth/callback`, exactly this one, no wildcard |
| Return address at Google | `https://<project-ref>.supabase.co/auth/v1/callback` |
| Apple client id in Supabase | `com.apps.winka.brainvolve` (the bundle id; no Services ID, no secret) |
| Function secrets, only to revoke at Apple | `BRAINVOLVE_APPLE_TEAM_ID`, `BRAINVOLVE_APPLE_KEY_ID`, `BRAINVOLVE_APPLE_PRIVATE_KEY` (text of the `.p8`) |
| Premium subscriptions, both stores | `brainvolve_premium_monthly`, `brainvolve_premium_yearly` |
| GitHub secrets (keep-alive) | `BRAINVOLVE_SUPABASE_URL`, `BRAINVOLVE_SUPABASE_PUBLISHABLE_KEY` |
| Environment for `supabase config push` | `BRAINVOLVE_GOOGLE_CLIENT_ID`, `BRAINVOLVE_GOOGLE_CLIENT_SECRET` |

## Release builds
Copy `brainvolve.cloud.example.json` to `brainvolve.cloud.json` (git-ignored),
fill in the project URL and the **publishable** key, never the secret one, and
build with it:
```
flutter build appbundle --release --split-debug-info=build/symbols --dart-define-from-file=brainvolve.cloud.json
flutter build ipa --release --split-debug-info=build/symbols --dart-define-from-file=brainvolve.cloud.json
```
Without the two values `brainvolveCloudConfigured` is a constant `false` and
the compiler removes the account screen and the client. A store build without
them would contradict the store texts.

## Checklist: an agent in a signed-in browser
1. **Supabase**, supabase.com > New project: name `brainvolve`, plan Free,
   region Southeast Asia (Singapore), Postgres 17. Free allows 2 active
   projects per account and Miyori uses one. Save the generated database
   password in `~/.secrets/`. Note the project ref.
2. In the repo: `npx supabase login`, `npx supabase link --project-ref <ref>`,
   `npx supabase migration list` (nothing remote yet), `npx supabase db push`,
   `npx supabase functions deploy delete-brainvolve-account`. The function
   works without a secret of ours; Supabase provides the URL and the keys.
3. **Google Cloud**, console.cloud.google.com: new project `brainvolve-winka`.
   - Google Auth Platform > Branding: app name `Brainvolve`, support and
     developer contact `apps.winka.studio@gmail.com`, home page
     `https://winka.top/en/apps/brainvolve/`, privacy
     `https://winka.top/en/apps/brainvolve/privacy/`, terms
     `https://winka.top/en/apps/brainvolve/terms/`, authorized domains
     `winka.top` and `<project-ref>.supabase.co`, no logo (a logo starts brand
     verification).
   - Audience: External, then **Publish app** so that it is In production.
   - Data access: `openid`, `email`, `profile`, nothing else.
   - Clients > Create client > **Web application**, name
     `Brainvolve Supabase Auth`, no JavaScript origin, authorized redirect URI
     `https://<project-ref>.supabase.co/auth/v1/callback`.
   - No Android or iOS client and no SHA-1: sign-in runs in the browser.
   - Put id and secret into `~/.secrets/`, not into the repo.
4. **Supabase dashboard > Authentication**, by hand (or set the two Google
   environment variables, then `npx supabase config diff` and `config push`):

   | Dashboard | Value |
   |---|---|
   | Sign In / Providers > Allow new users to sign up | on |
   | ... > Allow anonymous sign-ins | off |
   | ... > Email | **off** |
   | ... > Google | on, client id and secret from step 3, "Skip nonce checks" off |
   | ... > Apple | on, Client IDs `com.apps.winka.brainvolve`, secret key empty |
   | URL Configuration > Site URL | `https://winka.top` |
   | URL Configuration > Redirect URLs | `brainvolve://auth/callback` only |
   | Rate Limits | leave the defaults |
   | Project Settings > Data API > Exposed schemas | `public` only, never `brainvolve_cloud` |
   | Edge Functions > delete-brainvolve-account > Verify JWT with legacy secret | **off** (sessions are signed with ES256; the function checks them) |

5. **GitHub**, repo Settings > Secrets and variables > Actions: add the two
   keep-alive secrets. Then Actions > Supabase keep-alive > Run workflow; it
   must print `HTTP 200`. Until the secrets exist it only prints a warning.
6. **Texts:** publish the website text and fill in the store forms from
   `docs/store/ACCOUNT_AND_PRIVACY_TEXTS.md` before the first build with the
   cloud goes to review.
7. **Check with a Play-installed build:** sign in, back up, restore on a second
   device, cancel once in the browser, delete the account, and see in the
   dashboard that the user is gone.

## Checklist: needs the owner
1. Passwords and 2FA for Supabase, Google, GitHub and Apple when a browser is
   not signed in.
2. **Apple Developer portal** (2FA; an agent can fill the forms afterwards):
   - Identifiers > App IDs: `com.apps.winka.brainvolve`, capabilities Sign in
     with Apple and In-App Purchase. Sign-in needs nothing else.
   - Before the first iOS review, for revoking on deletion: Keys, create one
     with Sign in with Apple for that App ID. The `.p8` can be downloaded only
     once; keep it in `~/.secrets/` and note Key ID and Team ID. It does not
     expire. Then
     `npx supabase secrets set BRAINVOLVE_APPLE_TEAM_ID=… BRAINVOLVE_APPLE_KEY_ID=… "BRAINVOLVE_APPLE_PRIVATE_KEY=$(cat AuthKey_….p8)"`.
3. **Stores:** create the two Premium subscriptions with the ids above.
4. **Mac:** the iOS build has never been compiled with these changes. Build it
   and check that signing accepts `Runner/Runner.entitlements` (Sign in with
   Apple in the provisioning profile). Then on a real iPhone and an iPad: the
   Apple sheet, closing it (no error text), "Hide My Email"; Google sign-in (the
   page opens inside the app and closes by itself); backup and restore; deletion
   with each provider. After deleting an Apple account, Brainvolve must be gone
   from Settings > your name > Sign in with Apple.
5. Approve the store texts and the website text. The 30 days for deletion
   requests by email are approved (2026-12-22).

A Free project pauses after about 7 days without database activity; the
workflow prevents that. If it happens anyway, resume it in the dashboard:
playing is not affected, backup and sign-in fail until then. Free has no
database backups either. GitHub switches scheduled workflows off after 60 days
without a commit in a public repository.

## Design decisions
- Apple sign-in (iOS only) is the system sheet, through the plugin
  `sign_in_with_apple`. Apple gets the SHA-256 of a random nonce, Supabase the
  nonce and the identity token (`signInWithIdToken`). The app asks for the email
  address only. Supabase needs a secret and its renewal every 6 months only for
  the web flow:
  [Supabase, Login with Apple](https://supabase.com/docs/guides/auth/social-login/auth-apple).
- Apple wants tokens revoked when an account is deleted
  ([account deletion](https://developer.apple.com/support/offering-account-deletion-in-your-app/),
  [TN3194](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple)).
  Nothing of Apple's is stored: the confirmation before the deletion gives a
  one-time code (five minutes), and after deleting the account the function
  trades it for a token and revokes that. The app asks again when the code is
  older than four minutes. **Without the three function secrets, or when Apple
  refuses, the account is deleted all the same** and the app tells the user to
  remove Brainvolve in Settings, which is Apple's own fallback in TN3194. An
  account with both providers is confirmed with Apple on iOS for this reason;
  on Android it gets the same hint.
- Google sign-in is Miyori's PKCE flow: the provider's page opens in the browser (iOS:
  a Safari page inside the app, because App Review objects to leaving the app)
  and returns a one-time code to `brainvolve://auth/callback`. The code is
  worthless without the verifier in the device's secure storage. Links that
  carry a session are ignored.
- Deletion asks for the provider sign-in again. The function itself refuses
  (403 `confirm`) unless the session's Google or Apple sign-in is younger than
  10 minutes; refreshing a session does not count. If another account comes
  back, nothing is deleted and the app signs out before anything is uploaded.
- The same address used with Google and Apple is one account. With Apple's
  "Hide My Email" it is not, and such an account cannot be opened on Android,
  where only Google is offered. A backup file still moves the progress.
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
- Resetting the progress on a device forgets its cloud revision, so the cloud
  copy stays complete until the user restores it or deletes the account.
- A refused push is resolved without the user in two cases only: the server's
  copy is this device's own upload whose answer never arrived (fingerprint in
  `cloud_unconfirmed.<user>`), or the server has no copy at all.
- A restore, from the cloud or a file, leaves out entries it cannot read and
  says how many; before 2026-12-23 one bad entry blocked the whole backup. Its
  reason for failing is in the device log ("Cloud restore failed: ...").
  Open: BRAIN38-01, one restore that failed three times on an emulator. Saved
  sessions of all 185 games, a finished daily exercise, the garden and the
  settings pass the client, this SQL and a restore (`backup_all_games_test`),
  so its cause is not known. If it comes back, read that line and the
  project's API log for `brainvolve_sync_pull` first.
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
