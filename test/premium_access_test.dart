import 'dart:async';
import 'dart:io';

import 'package:cognivia/app/cognivia_app.dart';
import 'package:cognivia/core/storage/backup_files_native.dart';
import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/challenge/daily_challenge.dart';
import 'package:cognivia/features/library/game_library_screen.dart';
import 'package:cognivia/features/modes/endless_screen.dart';
import 'package:cognivia/features/modes/local_duel_screen.dart';
import 'package:cognivia/features/purchases/paywall_screen.dart';
import 'package:cognivia/features/purchases/premium_access.dart';
import 'package:cognivia/features/purchases/store_purchase_gateway.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' as iap;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

void main() {
  const monthly = StoreProduct(
    id: 'brainvolve_premium_monthly',
    title: 'Brainvolve Premium (monthly) (Brainvolve: Brain Games)',
    description: 'All games',
    price: '49.000 ₫',
  );

  test(
    'a purchase grants premium, caches it and completes the order',
    () async {
      final gateway = _FakeGateway(products: [monthly]);
      final cache = _MemoryCache();
      var now = 1000;
      final access = PremiumAccess(
        gateway: gateway,
        cache: cache,
        clock: () => now,
      );
      await access.start();
      expect(access.entitled, isFalse);
      expect(access.products.single.price, '49.000 ₫');

      await access.buy(monthly);
      gateway.emit(
        const PurchaseUpdate(
          productId: 'brainvolve_premium_monthly',
          state: PurchaseState.pending,
        ),
      );
      await pumpEventQueue();
      expect(access.flow, PremiumFlow.pending);
      gateway.emit(
        const PurchaseUpdate(
          productId: 'brainvolve_premium_monthly',
          state: PurchaseState.purchased,
          needsCompletion: true,
        ),
      );
      await pumpEventQueue();
      expect(access.entitled, isTrue);
      expect(gateway.completed, 1);
      expect(cache.value?.productId, 'brainvolve_premium_monthly');

      // Offline, the last verification lasts for the grace period only.
      now += PremiumAccess.offlineGrace.inMilliseconds;
      expect(access.entitled, isTrue);
      now += 1;
      expect((access.entitled, access.needsReconnect), (false, true));
      access.dispose();
    },
  );

  for (final (platform, sold) in const [
    (TargetPlatform.iOS, true),
    (TargetPlatform.android, true),
    (TargetPlatform.windows, false),
  ]) {
    testWidgets(
      'a store out of reach on ${platform.name} is said plainly',
      (tester) async {
        final access = PremiumAccess(
          gateway: const UnavailablePurchaseGateway(),
          cache: _MemoryCache(),
        );
        addTearDown(access.dispose);
        await tester.binding.setSurfaceSize(const Size(400, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PaywallScreen(access: access),
          ),
        );
        await tester.pumpAndSettle();
        // A phone is not told that Premium is sold in the phone apps.
        final other = find.textContaining('Android and iOS apps');
        expect(other, sold ? findsNothing : findsOneWidget);
        expect(
          find.textContaining('not available from the store'),
          sold ? findsOneWidget : findsNothing,
        );
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }

  test('unknown products, errors and cancels never grant premium', () async {
    final gateway = _FakeGateway(products: [monthly]);
    final access = PremiumAccess(gateway: gateway, cache: _MemoryCache());
    await access.start();
    gateway.emit(
      const PurchaseUpdate(productId: 'other', state: PurchaseState.purchased),
    );
    await pumpEventQueue();
    expect(access.entitled, isFalse);
    gateway.emit(
      const PurchaseUpdate(
        productId: 'brainvolve_premium_monthly',
        state: PurchaseState.error,
      ),
    );
    await pumpEventQueue();
    expect((access.entitled, access.flow), (false, PremiumFlow.failed));
    gateway.emit(
      const PurchaseUpdate(
        productId: 'brainvolve_premium_monthly',
        state: PurchaseState.canceled,
      ),
    );
    await pumpEventQueue();
    expect((access.entitled, access.flow), (false, PremiumFlow.idle));
    access.dispose();
  });

  test('the owned-purchases check restores and revokes access', () async {
    final cache = _MemoryCache()
      ..value = const PremiumEntitlement(
        productId: 'brainvolve_premium_yearly',
        verifiedMs: 0,
      );
    final revoked = PremiumAccess(
      gateway: _FakeGateway(products: [monthly], owned: const []),
      cache: cache,
      clock: () => 10,
    );
    await revoked.start();
    expect((revoked.entitled, cache.value), (false, null));

    final restored = PremiumAccess(
      gateway: _FakeGateway(
        products: [monthly],
        owned: const [
          PurchaseUpdate(
            productId: 'brainvolve_premium_yearly',
            state: PurchaseState.purchased,
          ),
        ],
      ),
      cache: cache,
      clock: () => 20,
    );
    await restored.start();
    expect(restored.entitled, isTrue);
    expect(cache.value?.verifiedMs, 20);

    // An unknown owned state (offline) keeps the cached access.
    final offline = PremiumAccess(
      gateway: _FakeGateway(products: [monthly], owned: null),
      cache: cache,
      clock: () => 30,
    );
    await offline.start();
    expect((offline.entitled, cache.value?.verifiedMs), (true, 20));
  });

  group('a subscription that ends while the app runs', () {
    const active = PurchaseUpdate(
      productId: 'brainvolve_premium_monthly',
      state: PurchaseState.purchased,
    );
    late _FakeGateway gateway;
    late _MemoryCache cache;
    late PremiumAccess access;

    setUp(() async {
      gateway = _FakeGateway(products: [monthly], owned: const [active]);
      cache = _MemoryCache();
      access = PremiumAccess(gateway: gateway, cache: cache);
      await access.start();
      expect(access.entitled, isTrue);
    });
    tearDown(() {
      access.dispose();
      premiumUnlocked.value = false;
    });

    test('is locked by the next check', () async {
      gateway.owned = const [];
      await access.refresh();
      expect(
        (access.entitled, premiumUnlocked.value, cache.value),
        (false, false, null),
      );
    });

    test('is locked by Restore', () async {
      gateway.owned = const [];
      await access.restore();
      expect((access.entitled, access.flow), (false, PremiumFlow.idle));
    });

    test('a store that fails or cannot tell keeps access', () async {
      gateway.owned = null;
      await access.refresh();
      await access.restore();
      expect((access.entitled, access.flow), (true, PremiumFlow.idle));
      gateway.answer = () => throw StateError('offline');
      await access.refresh();
      await access.restore();
      expect(access.entitled, isTrue);
      gateway
        ..answer = null
        ..owned = const []
        ..restoreFails = true;
      await access.restore();
      expect((access.entitled, access.flow), (true, PremiumFlow.failed));
      expect(cache.value, isNotNull);
    });

    test('a purchase made during a check wins over its old answer', () async {
      gateway.owned = const [];
      await access.refresh();
      final slow = Completer<List<PurchaseUpdate>?>();
      gateway.answer = () => slow.future;
      final check = access.refresh();
      gateway.emit(active);
      await pumpEventQueue();
      slow.complete(const []);
      await check;
      expect(access.entitled, isTrue);
    });
  });

  group('acknowledging', () {
    const unacknowledged = PurchaseUpdate(
      productId: 'brainvolve_premium_monthly',
      state: PurchaseState.purchased,
      needsCompletion: true,
    );
    const pending = PurchaseUpdate(
      productId: 'brainvolve_premium_monthly',
      state: PurchaseState.pending,
      needsCompletion: true,
    );
    late _FakeGateway gateway;
    late PremiumAccess access;

    setUp(() {
      gateway = _FakeGateway(products: [monthly], owned: const []);
      access = PremiumAccess(gateway: gateway, cache: _MemoryCache());
    });
    tearDown(() {
      access.dispose();
      premiumUnlocked.value = false;
    });

    test('a purchase first found at startup is completed', () async {
      gateway.owned = const [unacknowledged];
      await access.start();
      expect((access.entitled, gateway.completed), (true, 1));
    });

    test('a purchase first found on resume or Restore is completed', () async {
      await access.start();
      gateway.owned = const [unacknowledged];
      await access.refresh();
      expect((access.entitled, gateway.completed), (true, 1));
      await access.restore();
      expect(gateway.completed, 2);
    });

    test('a completed purchase is not completed again', () async {
      gateway.owned = const [
        PurchaseUpdate(
          productId: 'brainvolve_premium_monthly',
          state: PurchaseState.purchased,
        ),
      ];
      await access.start();
      expect((access.entitled, gateway.completed), (true, 0));
    });

    test('a failed completion keeps access and is tried again', () async {
      gateway
        ..owned = const [unacknowledged]
        ..completeFails = true;
      await access.start();
      expect((access.entitled, access.flow), (true, PremiumFlow.idle));
      gateway.emit(unacknowledged);
      await pumpEventQueue();
      expect((access.entitled, gateway.completed), (true, 0));
      gateway.completeFails = false;
      await access.refresh();
      expect((access.entitled, gateway.completed), (true, 1));
    });

    test('an answer older than a new purchase still completes', () async {
      await access.start();
      final slow = Completer<List<PurchaseUpdate>?>();
      gateway.answer = () => slow.future;
      final check = access.refresh();
      gateway.emit(
        const PurchaseUpdate(
          productId: 'brainvolve_premium_monthly',
          state: PurchaseState.purchased,
        ),
      );
      await pumpEventQueue();
      slow.complete(const [unacknowledged]);
      await check;
      expect((access.entitled, gateway.completed), (true, 1));
    });

    test('a pending purchase is never completed or unlocked', () async {
      gateway.owned = const [pending];
      await access.start();
      await access.refresh();
      await access.restore();
      gateway.emit(pending);
      await pumpEventQueue();
      expect((access.entitled, gateway.completed), (false, 0));
      // The payment went through later.
      gateway.owned = const [unacknowledged];
      await access.refresh();
      expect((access.entitled, gateway.completed), (true, 1));
    });

    test(
      'Google Play restoring a pending purchase reports it pending',
      () async {
        // The plugin marks everything it restores as restored.
        GooglePlayPurchaseDetails restored(PurchaseStateWrapper state) =>
            GooglePlayPurchaseDetails.fromPurchase(
              PurchaseWrapper(
                orderId: 'order',
                packageName: 'app',
                purchaseTime: 0,
                purchaseToken: 'token',
                signature: '',
                products: const ['brainvolve_premium_monthly'],
                isAutoRenewing: true,
                originalJson: '{}',
                isAcknowledged: false,
                purchaseState: state,
              ),
            ).single..status = iap.PurchaseStatus.restored;
        final store = StorePurchaseGateway(
          _FakePlugin([
            restored(PurchaseStateWrapper.pending),
            restored(PurchaseStateWrapper.purchased),
          ]),
        );
        final updates = await store.updates.first;
        expect(
          [for (final u in updates) u.state],
          [PurchaseState.pending, PurchaseState.restored],
        );
      },
    );
  });

  test(
    'without a store premium stays off and the cache is untouched',
    () async {
      final access = PremiumAccess(
        gateway: const UnavailablePurchaseGateway(),
        cache: _MemoryCache(),
      );
      await access.start();
      expect((access.storeAvailable, access.entitled), (false, false));
    },
  );

  test('SQLite keeps the entitlement and gains its table on upgrade', () async {
    final folder = await Directory.systemTemp.createTemp('premium');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/progress.sqlite');
    var store = MemorySqlStore(NativeDatabase(file));
    expect(await store.loadEntitlement(), isNull);
    await store.saveEntitlement(
      const PremiumEntitlement(
        productId: 'brainvolve_premium_yearly',
        verifiedMs: 5,
      ),
    );
    await store.close();
    store = MemorySqlStore(
      NativeDatabase(
        file,
        setup: (database) {
          if (database.userVersion == 17) {
            database.execute('DROP TABLE app_state');
            database.execute('PRAGMA user_version = 15');
          }
        },
      ),
    );
    addTearDown(store.close);
    expect(await store.loadEntitlement(), isNull);
    await store.saveEntitlement(
      const PremiumEntitlement(
        productId: 'brainvolve_premium_monthly',
        verifiedMs: 9,
      ),
    );
    expect((await store.loadEntitlement())?.verifiedMs, 9);
    await store.saveEntitlement(null);
    expect(await store.loadEntitlement(), isNull);
  });

  test('one premium game is free each week, the same all week', () {
    final monday = weeklyFreeGame(DateTime(2026, 12, 7, 8));
    expect(monday.access, GameAccess.premium);
    expect(weeklyFreeGame(DateTime(2026, 12, 13, 23)), monday);
    expect(weeklyFreeGame(DateTime(2026, 12, 14, 1)), isNot(monday));
  });

  test('unlocked premium widens personal modes but not shared ones', () {
    addTearDown(() => premiumUnlocked.value = false);
    final duelFree = LocalDuelSetupScreen.games.length;
    final endlessFree = EndlessSetupScreen.games.length;
    final daily = DailyChallenge.pool.length;
    premiumUnlocked.value = true;
    expect(LocalDuelSetupScreen.games.length, greaterThan(duelFree));
    expect(
      LocalDuelSetupScreen.games.any((g) => g.access == GameAccess.premium),
      isTrue,
    );
    expect(EndlessSetupScreen.games.length, greaterThan(endlessFree));
    expect(EndlessSetupScreen.games.every((g) => !g.authoredContent), isTrue);
    expect(DailyChallenge.pool.length, daily);
  });

  testWidgets('coming back to the app asks the store again', (tester) async {
    final store = MemorySqlStore(NativeDatabase.memory());
    final gateway = _FakeGateway(
      products: [monthly],
      owned: const [
        PurchaseUpdate(
          productId: 'brainvolve_premium_monthly',
          state: PurchaseState.purchased,
        ),
      ],
    );
    final access = PremiumAccess(gateway: gateway, cache: _MemoryCache());
    addTearDown(() => premiumUnlocked.value = false);
    await tester.runAsync(access.start);
    await tester.pumpWidget(
      CogniviaApp(
        sessionStore: store,
        logicStore: store,
        colorStore: store,
        additionStore: store,
        additionAssessmentStore: store.additionAssessment,
        rotationStore: store,
        reactionStore: store,
        wordStore: store,
        waterStore: store,
        patternStore: store,
        expansionStore: store,
        dualStore: store,
        settingsStore: store,
        historyStore: store,
        gardenStore: store,
        trainingProgressStore: store,
        dailyTrainingStore: store,
        backupStore: store,
        backupFiles: platformBackupFiles(),
        premium: access,
      ),
    );
    expect(access.entitled, isTrue);
    gateway.owned = const [];
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.runAsync(pumpEventQueue);
    expect(access.entitled, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(store.close);
    await tester.pump(const Duration(minutes: 1));
    access.dispose();
  });

  testWidgets('a locked game offers the paywall with store prices', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final copy = lookupAppLocalizations(const Locale('vi'));
    final gateway = _FakeGateway(products: [monthly]);
    final access = PremiumAccess(gateway: gateway, cache: _MemoryCache());
    await tester.runAsync(access.start);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PremiumGameLockedScreen(
          game: GameDefinition.numberRecall,
          premium: access,
        ),
      ),
    );
    await tester.tap(find.text(copy.premiumSee));
    await tester.pumpAndSettle();
    // The app's own plan name and the billing period, never the store title.
    expect(find.textContaining('Brainvolve: Brain Games'), findsNothing);
    expect(find.text(copy.premiumCancelAnytime('Google Play')), findsOneWidget);
    final plan = find.text('Gói tháng · 49.000 ₫ mỗi tháng');
    expect(plan, findsOneWidget);
    await tester.tap(plan);
    await tester.pump();
    expect(gateway.bought, ['brainvolve_premium_monthly']);
    gateway.emit(
      const PurchaseUpdate(
        productId: 'brainvolve_premium_monthly',
        state: PurchaseState.purchased,
      ),
    );
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
    expect(find.text(copy.premiumActive), findsOneWidget);
    expect(find.byType(PaywallScreen), findsOneWidget);
    access.dispose();
  });
}

final class _MemoryCache implements EntitlementCache {
  PremiumEntitlement? value;

  @override
  Future<PremiumEntitlement?> loadEntitlement() async => value;

  @override
  Future<void> saveEntitlement(PremiumEntitlement? entitlement) async =>
      value = entitlement;
}

final class _FakeGateway implements PurchaseGateway {
  _FakeGateway({required this.products, this.owned});

  final List<StoreProduct> products;
  List<PurchaseUpdate>? owned;

  /// Overrides [owned], for a store that is slow or fails.
  Future<List<PurchaseUpdate>?> Function()? answer;
  var restoreFails = false;
  var completeFails = false;
  final _controller = StreamController<List<PurchaseUpdate>>.broadcast();
  final bought = <String>[];
  var completed = 0;

  void emit(PurchaseUpdate update) => _controller.add([update]);

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<List<StoreProduct>> queryProducts(Set<String> ids) async => [
    for (final p in products)
      if (ids.contains(p.id)) p,
  ];

  @override
  Stream<List<PurchaseUpdate>> get updates => _controller.stream;

  @override
  Future<void> buy(StoreProduct product) async => bought.add(product.id);

  @override
  Future<void> restore() async {
    if (restoreFails) throw StateError('store');
  }

  @override
  Future<List<PurchaseUpdate>?> ownedPurchases() async =>
      answer == null ? owned : await answer!();

  @override
  Future<void> complete(PurchaseUpdate update) async {
    if (completeFails) throw StateError('store');
    completed++;
  }
}

final class _FakePlugin extends Fake implements iap.InAppPurchase {
  _FakePlugin(this.purchases);

  final List<iap.PurchaseDetails> purchases;

  @override
  Stream<List<iap.PurchaseDetails>> get purchaseStream =>
      Stream.value(purchases);
}
