import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../games/framework/game_definition.dart';

/// A subscription product as the store describes it. [price] is the store's
/// own localized string; the app never hardcodes prices.
@immutable
final class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
  });

  final String id;
  final String title;
  final String description;
  final String price;
}

enum PurchaseState { pending, purchased, restored, canceled, error }

@immutable
final class PurchaseUpdate {
  const PurchaseUpdate({
    required this.productId,
    required this.state,
    this.needsCompletion = false,
    this.token,
  });

  final String productId;
  final PurchaseState state;
  final bool needsCompletion;

  /// Platform object the gateway needs to complete the transaction.
  final Object? token;
}

/// The store boundary. The app talks to Google Play and the App Store only
/// through this, so tests and unsupported platforms can swap it out.
abstract interface class PurchaseGateway {
  Future<bool> isAvailable();
  Future<List<StoreProduct>> queryProducts(Set<String> ids);
  Stream<List<PurchaseUpdate>> get updates;
  Future<void> buy(StoreProduct product);
  Future<void> restore();

  /// Purchases the platform reports as currently owned, or null when the
  /// platform can only report them through [restore] and [updates].
  Future<List<PurchaseUpdate>?> ownedPurchases();
  Future<void> complete(PurchaseUpdate update);
}

/// The last verified premium access, kept so the app works offline.
@immutable
final class PremiumEntitlement {
  const PremiumEntitlement({required this.productId, required this.verifiedMs});

  final String productId;
  final int verifiedMs;

  Map<String, Object?> toJson() => {
    'productId': productId,
    'verifiedMs': verifiedMs,
  };

  static PremiumEntitlement? fromJson(Map<String, Object?>? json) {
    final id = json?['productId'], verified = json?['verifiedMs'];
    return id is String && verified is int
        ? PremiumEntitlement(productId: id, verifiedMs: verified)
        : null;
  }
}

abstract interface class EntitlementCache {
  Future<PremiumEntitlement?> loadEntitlement();
  Future<void> saveEntitlement(PremiumEntitlement? entitlement);
}

enum PremiumFlow { idle, loading, pending, failed }

/// Premium is sold in the phones' stores only. Everywhere else its games are
/// not listed at all: nobody there could open them.
bool get premiumIsSold =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Whether premium games are open, for game lists that have no access to
/// the controller. Shared seeded modes (challenges, training plans,
/// Campaign) stay on the free games so every player gets the same puzzles.
final premiumUnlocked = ValueNotifier<bool>(false);

/// One premium game is free for everyone each Monday-start week, the same
/// game on every device, so players can try premium before paying.
GameDefinition weeklyFreeGame(DateTime now) {
  final premium = [
    for (final g in GameDefinition.values)
      if (g.access == GameAccess.premium) g,
  ];
  final day = DateTime.utc(now.year, now.month, now.day);
  final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
  final week =
      monday.millisecondsSinceEpoch ~/ (7 * Duration.millisecondsPerDay);
  return premium[(week * 37) % premium.length];
}

/// Games a player can open right now.
bool isPlayable(GameAccess access) =>
    access == GameAccess.free || premiumUnlocked.value;

/// Premium access for the app. Access comes only from the store: a purchase
/// or restore grants it, and an owned-purchases check that no longer finds
/// the subscription removes it. Offline, the last verification counts for
/// [offlineGrace], after which the player must reconnect once.
class PremiumAccess extends ChangeNotifier {
  PremiumAccess({
    required this.gateway,
    required this.cache,
    int Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  /// Subscription IDs to create in Google Play Console and App Store
  /// Connect before release.
  static const monthlyId = 'brainvolve_premium_monthly';
  static const yearlyId = 'brainvolve_premium_yearly';
  static const productIds = {monthlyId, yearlyId};
  static const offlineGrace = Duration(days: 7);

  final PurchaseGateway gateway;
  final EntitlementCache cache;
  final int Function() _clock;
  StreamSubscription<List<PurchaseUpdate>>? _subscription;

  PremiumEntitlement? _entitlement;
  var _storeAvailable = false;
  var _products = const <StoreProduct>[];
  var _flow = PremiumFlow.idle;
  var _grants = 0;

  bool get storeAvailable => _storeAvailable;
  List<StoreProduct> get products => _products;
  PremiumFlow get flow => _flow;
  PremiumEntitlement? get entitlement => _entitlement;

  bool get entitled =>
      _entitlement != null &&
      _clock() - _entitlement!.verifiedMs <= offlineGrace.inMilliseconds;

  /// True when access lapsed only because the device has been offline.
  bool get needsReconnect => _entitlement != null && !entitled;

  Future<void> start() async {
    _entitlement = await cache.loadEntitlement();
    premiumUnlocked.value = entitled;
    _set(PremiumFlow.loading);
    try {
      _storeAvailable = await gateway.isAvailable();
      if (!_storeAvailable) return _set(PremiumFlow.idle);
      _subscription ??= gateway.updates.listen(_onUpdates);
      _products = await gateway.queryProducts(productIds)
        ..sort((a, b) => a.id.compareTo(b.id));
      await _checkOwned();
      _set(PremiumFlow.idle);
    } on Object {
      _set(PremiumFlow.failed);
    }
  }

  Future<void> buy(StoreProduct product) async {
    _set(PremiumFlow.loading);
    try {
      await gateway.buy(product);
    } on Object {
      _set(PremiumFlow.failed);
    }
  }

  /// Asks the store again, for when the app comes back to the front: a
  /// subscription can end, or start, while the app is open. Nothing changes
  /// when the store cannot answer, so a paying player keeps access offline.
  Future<void> refresh() async {
    try {
      await _checkOwned();
    } on Object {
      // The last verified access still counts.
    }
  }

  Future<void> _checkOwned() async {
    final before = _grants;
    final owned = await gateway.ownedPurchases();
    // No answer changes nothing. Neither does one older than a purchase that
    // came in meanwhile, but what it lists may still need completing.
    if (owned == null) return;
    if (before == _grants) {
      final active = owned.where(
        (p) =>
            productIds.contains(p.productId) &&
            (p.state == PurchaseState.purchased ||
                p.state == PurchaseState.restored),
      );
      await _grant(active.isEmpty ? null : active.first.productId);
    }
    for (final purchase in owned) {
      await _complete(purchase);
    }
  }

  /// Tells the store that a purchase was delivered; Google Play refunds one
  /// left unacknowledged for three days. A pending payment is not a purchase
  /// yet. A failure takes nothing away: the store keeps reporting the
  /// purchase as incomplete, so the next check tries again.
  Future<void> _complete(PurchaseUpdate purchase) async {
    if (!purchase.needsCompletion || purchase.state == PurchaseState.pending) {
      return;
    }
    try {
      await gateway.complete(purchase);
    } on Object {
      // Tried again at the next check.
    }
  }

  Future<void> restore() async {
    _set(PremiumFlow.loading);
    try {
      await gateway.restore();
      // Restore only reports what is owned; what has ended is found here.
      await _checkOwned();
      _set(PremiumFlow.idle);
    } on Object {
      _set(PremiumFlow.failed);
    }
  }

  Future<void> _onUpdates(List<PurchaseUpdate> updates) async {
    for (final update in updates) {
      switch (update.state) {
        case PurchaseState.pending:
          _set(PremiumFlow.pending);
        case PurchaseState.purchased || PurchaseState.restored:
          if (productIds.contains(update.productId)) {
            await _grant(update.productId);
          }
          _set(PremiumFlow.idle);
        case PurchaseState.canceled:
          _set(PremiumFlow.idle);
        case PurchaseState.error:
          _set(PremiumFlow.failed);
      }
      await _complete(update);
    }
  }

  Future<void> _grant(String? productId) async {
    _grants++;
    _entitlement = productId == null
        ? null
        : PremiumEntitlement(productId: productId, verifiedMs: _clock());
    await cache.saveEntitlement(_entitlement);
    premiumUnlocked.value = entitled;
    notifyListeners();
  }

  void _set(PremiumFlow flow) {
    _flow = flow;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// For platforms without a store (Web, Windows): premium is not sold there.
final class UnavailablePurchaseGateway implements PurchaseGateway {
  const UnavailablePurchaseGateway();

  @override
  Future<bool> isAvailable() async => false;
  @override
  Future<List<StoreProduct>> queryProducts(Set<String> ids) async => const [];
  @override
  Stream<List<PurchaseUpdate>> get updates => const Stream.empty();
  @override
  Future<void> buy(StoreProduct product) async {}
  @override
  Future<void> restore() async {}
  @override
  Future<List<PurchaseUpdate>?> ownedPurchases() async => const [];
  @override
  Future<void> complete(PurchaseUpdate update) async {}
}
