# Audio guide

Cognivia has three original feedback cues shared by the ten playable references. The correct and review cues accompany visible feedback. The completion cue plays when a player solves a board or opens newly earned results. Sound starts muted by default and is independent of visual feedback and reduced motion. Settings includes playback preview and remembers the chosen state. Timed inputs are recorded before outcome audio, and the next timed round stops any lingering clip. [Sound settings](../lib/features/settings/settings_screen.dart) · [Shared sound hook](../lib/core/audio/feedback_audio.dart)

## Source and output

Regenerate the clips with python tools/asset_pipeline/render_feedback_audio.py. The source synthesizes every sample from three bounded harmonics with a smooth attack and decay. It imports no samples or instrument recordings. Each clip is mono PCM16 WAV at 24 kHz. The checked durations are 220 ms for correct feedback, 180 ms for review, and 370 ms for completion. Peak integer samples were 8,092, 6,485 and 9,598 respectively, with silent endpoints and headroom. [Generator](../tools/asset_pipeline/render_feedback_audio.py) · [Asset hashes and provenance](../assets/manifest.json)

## Runtime and limits

- Android uses a preloaded SoundPool with one output stream and releases the pool on engine cleanup. Backgrounding stops the active voice. Android AudioService recorded the Cognivia SoundPool voice starting when the preview was pressed. [Rendered Android settings](audit-evidence/android-feedback-sound-settings.png) · [Android bridge](../android/app/src/main/kotlin/com/example/cognivia/FeedbackSounds.kt) · [Android SoundPool](https://developer.android.com/reference/android/media/SoundPool)
- Chrome uses bounded local HTML audio clips. The harness observes an actual `ended` event from decoded playback in each of ten practice routes. It also checks the persisted opt-in and an absence of playback requests while muted. All three files are included in the offline release cache. [Chrome bridge](../lib/core/audio/feedback_audio_web.dart) · [Runtime harness](../tools/qa/feedback_audio_smoke.py) · [Observed samples](audit-evidence/web-reference-audio.json)
- Windows includes a single-voice asynchronous WAV bridge. The release compiled and created the app window. Playback on desktop output devices still needs runtime verification. [Windows bridge](../windows/runner/feedback_sounds.cpp) · [Win32 waveform playback](https://learn.microsoft.com/en-us/windows/win32/multimedia/the-playsound-function)
- iOS has an ambient-session AVAudioPlayer bridge. The Apple build, interruption behavior and audio on a real device are still unverified. [iOS bridge](../ios/Runner/AppDelegate.swift) · [AVAudioPlayer](https://developer.apple.com/documentation/avfaudio/avaudioplayer)

Remaining acceptance gates include physical listening and sound-latency measurements, category palettes, music and ambient loops, separate music and haptic controls, and route and interruption matrix coverage. [Production specification](../COGNIVIA_MASTER_PROMPT.md#17-audio-production-and-runtime)

## Sound Memory tones

The tone bank contains fifteen original mono PCM16 clips, each 240 ms at 24 kHz. Five frequencies from 392 Hz to 659.25 Hz use the same pitch identity across three voices. The source synthesizes bounded harmonics with zero endpoints and a target digital RMS of 3,000 PCM units. Perceived loudness and audio latency still need device calibration. [Generator](../tools/asset_pipeline/render_sound_memory_audio.py) · [Verified asset properties](audit-evidence/sound-memory-decoded-tones.json)

Listening is opt-in from the Sound Memory setup. A failed playback holds the current pitch for retry. The visual mode is silent and presents matching pitch bars and labels. Chrome decoded all 13 study cues and confirmed exact recovery of the second cue and zero audio requests in silent practice. The native Android debug preview captured a SoundPool start and completed audible practice. The packaged web release includes all fifteen clips in the offline cache. The mobile release entry is locked pending verified entitlement. [Runtime harness](../tools/qa/sound_memory_smoke.py) · [Android playback](audit-evidence/android-sound-memory-audio-preview.png) · [Game verification](PRODUCTION_AUDIT.md#sound-memory-verification)
