# Subscription policy and verification

## Current behavior

All 25 free games are available. Mobile lists the implemented Object Recall mechanic with an explicit locked status while verified access is unavailable. The Web and Windows catalogs expose the free edition. The Android connectivity spike is an isolated QA build with a separate application ID. It checks whether the native billing connection is available. On the Android API 35 emulator, the x64 release built with Flutter in_app_purchase 3.3.1, installed and returned available in two sequential executions. The first concurrent emulator attempt timed out. [Probe and reproduction](../tools/qa/probe_native_billing.py) · [Rendered probe](audit-evidence/android-play-billing-probe.png) · [Mobile lock](audit-evidence/android-object-recall-locked.png) · [Flutter plugin](https://pub.dev/packages/in_app_purchase)

| Platform | Verified capability | Open inputs |
| --- | --- | --- |
| Android | Local probe, Play Store present and native billing connection available | Owner-approved application ID, Play Console product and plan IDs, license-test account, signed app and documented verification approach within the no-custom-backend constraint |
| iOS | StoreKit 2 feasibility confirmed in the official APIs and Flutter plugin documentation | macOS and Xcode, owner-approved bundle ID, signed runner, approved store agreement, configured products and sandbox account |
| Windows | Local free app | Owner-approved monetization strategy |
| Web | Local free app | Owner-approved monetization strategy |

Google Play requires the test package to match its registered app and the device account to be a configured license tester for the sideload testing flow. The production flow needs authenticated purchase and subscription verification before granting benefits. Verify and acknowledge transactions and observe cancellation, payment hold, grace, expiry, refund and revocation. Product availability alone establishes none of those states. [Google Play testing](https://developer.android.com/google/play/billing/test) · [Google Play integration](https://developer.android.com/google/play/billing/integrate) · [Google Play purchase verification](https://developer.android.com/google/play/billing/security)

For Apple, verify signed StoreKit results and check the subscription state and expiry before access. The current-entitlements API supplies relevant verified transactions for active and grace-period subscriptions and excludes revocations. Apple sandbox verification uses approved products, a signed development or TestFlight build and an account from the same developer organization. [StoreKit entitlements](https://developer.apple.com/documentation/storekit/transaction/currententitlements) · [Apple sandbox configuration](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox)

## Release acceptance

The platform adapter needs explicit unknown, free, pending, active, grace, expired, revoked and error states. Purchases and restores must be idempotent. A checksum-valid gameplay backup must never grant entitlements. Verified access can be cached offline only within a documented time bound limited by known expiry. An unavailable store and its cached state must remain distinguishable. Maintain local progress and existing garden assets when access expires. The paywall must use store-originated price and interval, display relevant renewal and offer terms, and provide dismissal, restore, management, terms and privacy links. Product, entitlement, sandbox and cross-platform release evidence remain open. [Production directive](../COGNIVIA_MASTER_PROMPT.md#19-subscription-and-entitlement-architecture) · [Audit finding](PRODUCTION_AUDIT.md#aud-005)
