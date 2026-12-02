# Quality assurance report

The local release decision is no-go. The authoritative directive requires 155 distinct mechanics and 25 permanently free titles. The current build provides 10 independently exercised free references, with zero production-accepted titles. [Prioritized audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json)

## Verified execution

| Verification | Result |
| --- | --- |
| Dart and Flutter static analysis | No issues with the checked source, tests and replay tools |
| Flutter test suite with coverage | 178 tests passed, including monotonic time for three games, v10 time restore, comparable score groups, 200% Vietnamese layouts and the two recovered timed-cue regressions |
| Independent generated-content checks | 15,000 boards, 6,000 cards and arithmetic decks, 3,000 Reaction Tap plans, 3,000 overlapping Dual Task schedules and 6,000 bilingual Word Builder racks |
| Live Chrome | All ten references independently solved in the release builds, with narrow dark Vietnamese cases and restart evidence |
| Live Microsoft Edge | Edge 158.0.4370.45 passed desktop Memory Grid, restart, stale-tab protection, real file backup, replace cancellation and narrow Vietnamese practice |
| Android API 35 emulator | All ten references independently solved and reopened after force-stop, with offline play and native file picker evidence |
| Android artifact identity | The local QA APK verified with a debug certificate and `-qa` version suffix. An isolated 38.9 MB Android bundle passed JDK signature verification over 84 payload entries using a disposable certificate |
| Android scoped backup | Version 4 real export and merge reopened 14 checksummed snapshots with completed sessions across ten games |
| Mind Garden backup | Chrome moved three placed items and undo to a fresh profile. Android DocumentsUI included a placed item in a real v5 export and reopened it |
| Progression backup | Chrome restored an actual offline v6 export into a fresh profile. Android exported five Journey records and three daily activities, then merged the file without duplicate writes |
| Local progress reset | Chrome canceled without losing a real 500/500 and then cleared the gameplay, daily, XP and garden scopes after confirmation. The selected theme and downloaded backup survived. SQLite fault injection verified rollback |
| Primary navigation | Chrome used keyboard access to Train and played from Games. Insights showed the exact 500/500 and Journey showed 10 XP. Android exposed all five named tabs. The 320 px Vietnamese widget test used 200% text |
| Training activity | Chrome counted one live completion across all three windows, refreshed the 30- and 365-day windows with networking disabled and showed the Vietnamese dark empty state. Android reopened 10 saved completions from the same local day after force-stop. A widget test verified retry at 320 px and 200% text |
| Memory Grid active time | Chrome resumed the first board after a deliberate pause and reload, scored 500/500, recorded 2,748 ms over 10,329 ms of wall time, refreshed the activity window offline and restored the same time in Vietnamese from a real v8 download. Android scored 500/500 after backgrounding and two force-stops and showed 25 measured seconds in 1 of 14 completions. DocumentsUI exported 25,241 ms and ingested the file without duplicate writes |
| Quick Addition active time | Chrome reopened the exact second question after an intentional pause and reload, matched 1,295 ms in backup, CSV, JSON and offline Insights, and restored 100/100 in a fresh profile. Android recovered the exact question after backgrounding and force-stop and reopened 100/100. Both Android history files matched the 105,344 ms total in the v9 backup. Insights showed 1 minute 45 seconds from 2 of 15 completed sessions |
| Logic Grid active time | Chrome restored the saved selections, scored 100/100 and matched 7,932 ms in real backup, CSV and JSON and the offline activity summary. Android reopened 100/100 after backgrounding and force-stop and round-tripped 39,254 ms through a real v10 file with no duplicate writes. The widget test excluded paused and feedback intervals |
| First-run setup | Chrome solved a real matrix through a Logic recommendation, recovered it from Train after reload, edited the time target from Settings and persisted a skip in dark Vietnamese. Android restored goal and target after force-stop. The v10-to-v11 migration preserves accessibility and the active checkpoint |
| Optional arithmetic assessment | Chrome resumed the exact second question offline, finished 92/100, showed empty training history and 0 XP, exported and restored a real v7 archive into a fresh profile, and started a retake. Android resumed and reopened 100/100 across two force-stops. Android DocumentsUI re-imported the v7 file with one assessment and 13 ordinary sessions without duplicate writes |
| Optional daily reminders | Android API 35 showed the real permission dialog, kept reminders off after denial, retained an accepted time after force-stop, replaced it with one alarm, delivered offline in the system shade, scheduled the next day and removed the alarm on opt-out. Chrome verified both entry points show that the platform cannot schedule reminders. iOS has an adapter in source and awaits an Apple-host build |
| Shared checkpoint recovery | All ten screens use serialized writes and typed recovery. Chrome replayed all ten migrated paths across successive release builds. Android independently recovered seven migrated games after force-stop, including offline Memory Grid at 500/500. Exact write retry and stale rejection passed the shared test |
| Chrome cold offline | Reopened a new tab after the HTTP origin stopped, restored Memory Grid and committed another round to SQLite |
| Memory Grid recommendation | Chrome solved 15 starter boards across three sessions, reloaded, opted in and opened a five-mark self-paced Standard board |
| Quick Addition recommendation | Chrome solved 36 Starter questions, reloaded and obtained an opt-in Standard. Manual override worked. Two Standard decks with 32 skips triggered an opt-in return to the 12-question Starter deck. The new Android APK also recovered an ordinary checkpoint and reopened 100/100 |
| Settings restart | Chrome and Android restored Vietnamese, dark theme, larger text, high contrast and reduced motion |
| Mind Garden | Chrome earned flower inventory from a real completed session and recovered three placed items and undo. Android recovered a fern and its pending undo after force-stop |
| Journey | Chrome earned 10 XP from a real scored completion and verified it after reload. Android showed XP backfilled after a schema v7 upgrade |
| Daily Training | Chrome cold-reopened a stopped origin's cached build, resumed the same board, finished at 500/500 and reopened the final summary offline. Android resumed the same second board after force-stop and finished 500/500 |
| Completed history | Chrome and Android recorded a real 500/500 and opened the saved session in history |
| Personal bests | Chrome reopened a real 500/500 self-paced Starter record after reload and verified an empty record view for an unplayed game |
| Basic personal score trends | Chrome showed insufficient data after one completion, then displayed real 500/500 and 0/500 Starter self-paced scores in chronological order offline. Android reopened four comparable results from its saved history. The Vietnamese trend widget passed at 320 px and 200% text |
| Recovered timed cues | Chrome reopened the exact Color Conflict card and Dual Task pair, finished both at 100/100, and independently recomputed the displayed medians from eligible samples in real exported archives |
| Free history export | Chrome matched real CSV and JSON downloads to the score, exact measured time and v8 backup. Android DocumentsUI saved 14 matching completed records with 25,241 ms for the measured session and unknown time for older records |
| Logic Grid practice | Chrome corrected a wrong choice, followed two staged clues, solved the guided puzzle and verified that no completed play was created. Android completed the same guided puzzle |
| Feedback audio | Chrome reported actual decoded WAV playback in all ten references and a persisted mute control. Android AudioService reported native SoundPool start |
| Localized practice assets | Chrome rendered Vietnamese Pattern Matrix practice with external requests blocked. Bundled Roboto covered every printable glyph in the two localization catalogs |
| Asset verification | Twelve provenance entries and nine file hashes checked. The three iOS launch images passed dimensions and alpha checks from the source workspace |
| Windows | The release imported a real Chrome v8 file in an isolated profile, displayed time in Insights and exported CSV and JSON through native Save As. Both files matched the original session ID, 500/500 and 2,704 ms. Canceling Save As created no file. Additional scaling and screen-reader checks remain open |
| iOS | Runner exists. Build and physical validation are pending |

The browser harnesses used local release artifacts and input events. Web release `854893ef1fd8` occupied 36,909,973 bytes across 39 cached files. The Android arm64 and x64 release APK used local QA signing and occupied 43,950,274 bytes. Physical p95 frames, peak memory, battery, installed size, and cold start remain release gates. [Handoff commands](NEXT_ACTIONS.md) · [Captured screens](audit-evidence/)

The current LCOV report executed 917 of 942 lines across the ten game-rules files. Each reference exceeded the specification’s 85% pure-domain planning threshold, with individual coverage ranging from 92.3% to 100%. Release acceptance also requires the manual, platform, accessibility and production gates. [Per-game measured counts](task_manifest.json) · [Reference acceptance](REFERENCE_ACCEPTANCE.md)


## Local Web performance baseline

Five fresh Chrome 158 contexts on Windows opened the actual 36,562,251 byte release cache package over loopback HTTP, with service workers blocked during measurement. Median time from navigation to the enabled home launch was 422.4 ms. Median time to the enabled Memory Grid setup was 678.8 ms. The five solved Memory Grid rounds in the fifth context yielded 211 animation-frame intervals, with 5.6 ms p95 and 27.9 ms maximum. The browser exposed no LCP entry for the measured CanvasKit content. The 49,956,704 byte sample is live JavaScript heap after the last round. Frame intervals are browser callback spacing and this heap excludes native graphics, WASM, workers and other renderer memory. Physical mobile frame duration and overall peak memory remain unverified. [Raw benchmark](audit-evidence/web-local-performance.json) · [Reproduction](../tools/qa/web_performance.py)

Five fresh contexts with the Daily Training release measured 424 ms median to enabled home launch and 636.2 ms median to Memory Grid setup. The 100 animation-frame intervals in that run had a p95 and maximum of 16.8 ms. These callback intervals depend on browser scheduling and the serial sample does not establish device frame performance. [Updated local sample](audit-evidence/web-daily-training-performance.json)
