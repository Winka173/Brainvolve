# Cloud backend test, 2026-12-22

Scope: Supabase settings, SQL, the delete function and the app's client. No
hosted project was created or contacted. Nothing in the repo shows that one
exists (no project ref, no script passing the two build flags), so every test
build so far ran without the cloud and the user tests never touched it.

## Update, same day: Google and Apple instead of email codes
The email parts below (mail templates, SMTP, code length) are history: sign-in
is now Google, on iOS also Apple, and the templates are gone. `verify_jwt`, the
schemas, the SQL and the client fixes are unchanged. New: `brainvolve_ping`,
the ten-minute rule in the delete function, the redirect
`brainvolve://auth/callback` registered on Android and iOS. Counts now:
SQL 100 of 100 (WASM) and 104 of 104 (native), delete function 13 of 13, local
stack 5 of 5. The local stack plays the provider's page, checks the redirect
against `config.toml` and verifies the PKCE challenge. The real pages of Google
and Apple, and any iOS build, are not covered.

## Result
The design (RPC-only schema, row level security, optimistic revisions) held.
The settings would have made sign-in impossible for real players, and several
client bugs lost scores or blocked backups. All listed bugs are fixed.

| Suite | Result |
|---|---|
| `rpc_check.mjs`, Postgres 17 in WASM | 98 of 98 |
| the same on native Postgres 17 with two connections racing | 102 of 102 |
| `delete_account_test.ts` (Deno, mock endpoints) | 12 of 12 |
| `local_stack.mjs`: real client over HTTP, real SQL, real function | 4 of 4 |
| `cloud_sync_test.dart` | 20 of 20 |
| `cloud_account_test.dart` | 7 of 7 |
| Full `flutter test` | 1,165 passed, 4 skipped (the `local_stack.mjs` ones, run separately) |

Before the fixes: 26 of the first 96 SQL checks failed with only the first
migration; 11 of the 18 sync tests that compile against the old client failed;
the old function failed 10 of the 12 function tests, some of them only because
it sent the secret key where the tests now expect the publishable one.

## Settings that were wrong
1. **Mail templates missing.** Supabase's default mails contain a link and no
   code, while the app only accepts a typed code. Miyori has its own templates;
   Brainvolve had none. Added for new and returning addresses.
2. **No mail provider.** The built-in one delivers only to the project's own
   team and 2 mails an hour. The dashboard needs SMTP (owner step 5).
3. **Redirect `cognivia://auth/callback`** was allowed, but neither the Android
   manifest nor Info.plist registers it. Any app could claim it. Removed, and
   the client no longer looks for sessions in incoming links.
4. **Code length and lifetime** were left to defaults (1 hour). Now 6 digits,
   10 minutes, one mail a minute. Miyori uses 5 minutes; 10 leaves room for a
   slow free mail relay.
5. **`verify_jwt`** was off for the delete function. Only signed-in players
   call it (Miyori's is called by a cron job, hence off there). Now on; the
   function still checks the caller itself. **Off again 2026-12-23:** the
   hosted project signs sessions with ES256 and the platform's check accepts
   only the legacy secret.
6. **`graphql_public`** was exposed and unused. Removed.
7. **Function keys:** it read only the legacy `anon` and `service_role` keys,
   which Supabase is retiring in early 2027. It now prefers the new ones and
   never sends an `sb_secret_` key as a Bearer token.
8. **`search_path`** of the definer functions was the private schema; Supabase
   recommends empty. Changed.
9. **Android `INTERNET`** was not in our manifest. Release APKs did have it, but
   only because a library adds it. Now declared.

Correct as they were: private schema not exposed, RLS on every table, execute
revoked from `anon` even with Supabase's default grants, sign-up on,
confirmations on, Postgres 17.

## Bugs fixed
SQL, in a **second migration**, `202612220001_brainvolve_cloud_hardening.sql`.
The first one was not edited: we believe it was never deployed but cannot prove
it, and a second file is right in both cases.
- One entry with a huge or tiny number, an unknown time zone or multi-byte text
  made the whole batch fail, on every retry.
- The same session was counted again after a retry or a restore elsewhere.
- One account could add about 576,000 rows a day and fill the free 500 MB.
  Now the newest 2,000 sessions per account are kept.
- "Wait a minute" and "nothing stored" both returned 0. Now -2 and 0.
- The percentile counted the player against their own average, let equal scores
  differ in the last bit, and gave 0% or 100% for a missing or invalid share.
- Snapshot limit lowered from 6 to 4 MiB, objects only.

Client:
- Scores were lost after any failed upload, and everything beyond 50 on the
  first sign-in, because the watermark moved regardless. A session dated in the
  future (wrong clock) stopped all later scores.
- An upload whose answer got lost (the system suspends the app just after it is
  hidden) was later reported as "another device" and paused automatic backup.
- Two backups at once, or one right after start, produced the same false
  conflict. After a half-finished deletion the device could never back up again.
- Restore while offline said "No cloud backup yet".
- Kids-mode sessions became normal ones on the second device and would have
  gone into the shared percentile.
- Progress above one file (10,000 sessions or 4 MiB) could not be backed up.
- Signing out or deleting while the sign-out call failed threw or reported
  failure. A pending conflict carried over to the next account.
- The sign-in screen could not send a second code, blamed the address when the
  server said "too many requests", and showed success in the error colour.
- The percentile was asked again on every rebuild, and showed "1%" for a score
  that beats nobody.

Delete function: a repeated call after a lost answer said "invalid token"
although the account was gone; an outage also said "invalid token"; a timeout
crashed it; browsers were blocked (no CORS).

App Review: without the flags the account screen was compiled in but
unreachable. The switch is now a compile-time constant. Checked on release web
builds: without the flags `main.dart.js` contains none of the RPC names, the
delete function name or the sign-in texts; with the flags it contains them. The text "Cloud sync is not available in this build" is gone from
all languages. The iOS build itself was not checked here (no Mac).

## Size on the free plan
| Profile | Stored size |
|---|---|
| 10,000 sessions (largest single file) | 1.2 MB |
| 25,000 sessions (was refused before) | 3.0 MB |

Measured with Memory Grid sessions; other games differ. By the same rate 1,000
sessions need about 0.12 MB. At 0.2 to 0.5 MB per active account including
scores, 500 MB is on the order of 1,000 to 2,500 accounts.

## Every game and tier
All 185 game ids with the 3 tier names (555 combinations) are read from the
source and accepted by the real SQL. Shares are checked at 0, 1, a third and
the maximum for both scales (100 and 500). The 185 score formulas were not each
played to the end here; their own rules tests cover them, and the server skips
a share outside 0 to 1.

## Not checked, needs a hosted project
- Mail delivery, spam folders and the dashboard templates.
- The hosted gateway: body size for the largest backups (no documented limit
  found), key handling, `verify_jwt`, preflight requests.
- Session refresh over days, pausing and resuming.
- An iOS or Android device: no emulator or APK was used.

## Known and left
- A restore from a backup *file* does not carry the kids-mode marks; only the
  cloud does. The file format would need a new version.
- Scores are reported by the app and can be faked within the limits.
- A backup made by a newer app version cannot be restored by an older one; the
  message is the general "Sync failed".

## Sources (read 2026-12-22)
supabase.com/docs: guides/auth/rate-limits, auth-smtp,
auth-email-passwordless, guides/functions/auth, functions/secrets,
guides/api/api-keys, database/functions, guides/cli/config,
platform/free-project-pausing; supabase.com/pricing.
