# Release checklist

**Decision: no-go.** All 25 required free games are playable, including the ten reference implementations. The release still requires the complete 155-game catalog and reviewed reference acceptance. The project currently has zero production-accepted games. [Production audit](PRODUCTION_AUDIT.md) · [Executable inventory](task_manifest.json)

## Blockers

| Gate | Current evidence | Remaining work |
| --- | --- | --- |
| P0 catalog, modes and reference acceptance | All 25 mandatory free games playable. One hundred twenty-three premium games passed debug gameplay and mobile lock checks. | Finish reference review before scaling production. Implement the remaining 7 premium mechanics, connect verified access and complete the required mode matrix. [Reference gates](REFERENCE_ACCEPTANCE.md) |
| P0 procedure and scoring | Independent generator and score validation for the implemented games | Prove correctness and solvability for every required game and tier. Review human difficulty and outcome quality. [Registry](GAME_REGISTRY.md) |
| P0 offline and durable data | Ten scoped game checkpoint formats, restorable Garden, Daily Training and Journey data, and confirmed local reset. Chrome relaunched with its origin down. Android performed system-picker backup. | Verify all release modes, other production domains, corruption handling, device storage pressure and the full platform matrix. [Storage](STORAGE_AND_MIGRATIONS.md) |
| P0 native subscriptions | Google Play Billing connectivity in an isolated Android probe. StoreKit capabilities reviewed. | Configure production identifiers, priced products, offers, verifier and signed sandbox builds. Exercise pending, success, reconciliation, restore, refund, grace and expiry. [Subscription policy](SUBSCRIPTION_POLICY.md) |
| P0 signed distribution | QA Android APK and isolated signed-bundle probe, Chrome release bundle and Windows executable | Obtain owner-approved signing, appropriate host and Xcode, tested installer, supported minimum versions, privacy and legal materials, accessibility and store evidence. [Android signing](ANDROID_SIGNING.md) · [Audit findings](PRODUCTION_AUDIT.md#aud-006) |

## Platform evidence

| Platform | Available evidence | Acceptance still requires |
| --- | --- | --- |
| Android | API 35 emulator, arm64/x64 release APK, process death, offline gameplay, native backup, SoundPool output and offline notification delivery | Physical low- and mid-range devices, TalkBack, audio and input timing, reboot and time-zone reminder checks, signing and verified billing |
| iOS | Source runner and native file, audio and local notification adapters | Compile and sign on macOS, simulator and physical tests, VoiceOver, notification permission and delivery, interruptions and StoreKit sandbox |
| Windows | Release UI at 100% scaling opened a v8 Chrome backup, displayed its score and tracked time, then saved matching CSV and JSON through native dialogs | Installer, additional scaling settings, accessible input, sustained play and desktop audio-output tests |
| Web | Chrome and Edge release play, reload, stale-tab handling and invalid-backup rejection. Chrome also verified cold offline re-entry, settings and local performance | Full browser and WebView matrix, physical touch/input, profiling on target devices, eviction and private-storage handling |

## Quality gates

- Independent locale review and larger content sets remain open alongside the typed English and Vietnamese UI. [Language and localization findings](PRODUCTION_AUDIT.md#aud-009)
- Original starter sounds and visuals have provenance. Physical listening, readable device audio, the remaining feedback palette and garden ambience remain open. [Audio guide](AUDIO_GUIDE.md) · [Assets](../assets/manifest.json)
- Current accessibility evidence includes semantics, keyboard activation, alternate cues, 200% text tests and persisted motion preferences. Physical assistive-technology sessions remain due. [Accessibility matrix](ACCESSIBILITY_MATRIX.md)
- Browser loopback timing and package sizes have a reproducible baseline. App-profile frame duration, native peak memory, battery and thermal behavior remain due on representative hardware. [QA report](QA_REPORT.md)
- Daily Training has a durable starter with scoped backup. The other training modes, broad per-game adaptation, campaign and mastery content, insights and production Garden biomes remain due. [Daily Training](DAILY_TRAINING.md) · [Garden economy](GARDEN_ECONOMY.md) · [Adaptive difficulty](ADAPTIVE_DIFFICULTY.md)

Use the verified commands in the handoff and attach actual results against the corresponding manifest entry before changing acceptance. [Run commands](NEXT_ACTIONS.md)
