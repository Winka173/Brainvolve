# Android signing and application identity

The local QA path builds a release-mode APK under `com.apps.winka.brainvolve` with an Android debug certificate and `-qa` in its version name. The default `flutter build appbundle --release` path requires the explicit store distribution. Incomplete signing input, unreadable keystore, missing private-key alias or Android debug certificate stops that build. The application ID and the Kotlin namespace are both `com.apps.winka.brainvolve` in every build (since 22 December 2026; before that `com.example.cognivia`, a different app for Android that keeps its own data). [Gradle configuration](../android/app/build.gradle.kts) · [Android signing](https://developer.android.com/studio/publish/app-signing) · [Flutter Android release](https://docs.flutter.dev/deployment/android)

| Build environment variable | Store input |
| --- | --- |
| `COGNIVIA_ANDROID_DISTRIBUTION` | `store` for a distribution build and `qa` for a local APK. The default is `qa` |
| `COGNIVIA_ANDROID_APPLICATION_ID` | Optional. If set it must be `com.apps.winka.brainvolve`, or the build stops |
| `COGNIVIA_ANDROID_KEYSTORE` | Path to the approved upload or distribution keystore |
| `COGNIVIA_ANDROID_STORE_PASSWORD` | Keystore password |
| `COGNIVIA_ANDROID_KEY_ALIAS` | Private key alias |
| `COGNIVIA_ANDROID_KEY_PASSWORD` | Private key password |

Provide store inputs through the build environment and run `flutter build appbundle --release --split-debug-info=build/symbols --dart-define-from-file=brainvolve.cloud.json` ([cloud values](CLOUD_BACKEND.md)). For local QA, run `flutter build apk --release --target-platform android-arm64,android-x64`. Verify the package identity and signature with the SDK or JDK tools before an authorized upload. [App bundle build and verification](https://developer.android.com/build/building-cmdline) · [APK verification](https://developer.android.com/tools/apksigner)

Before the application ID was fixed, an isolated build with a disposable certificate and `dev.cognivia.qa.signingprobe` created a 38.9 MB `.aab`. JDK verification succeeded for all 84 payload entries and returned the probe certificate. The bundle manifest contained the probe application ID. The standard QA APK declared `com.example.cognivia` and `0.1.0-qa`, and Android's signature verifier reported the Android Debug certificate. Store-mode runs without an application ID or with a debug certificate failed. Requesting a bundle in QA mode also failed. Official store identity, certificates, sandbox accounts, certification and distribution remain outstanding. [Release checklist](RELEASE_CHECKLIST.md) · [Commercial verification](SUBSCRIPTION_POLICY.md)
