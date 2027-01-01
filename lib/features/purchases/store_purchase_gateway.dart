import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'premium_access.dart';

/// Google Play Billing and StoreKit through the `in_app_purchase` plugin.
/// Purchases are trusted as the platform reports them; there is no server.
final class StorePurchaseGateway implements PurchaseGateway {
  StorePurchaseGateway([InAppPurchase? plugin])
    : _plugin = plugin ?? InAppPurchase.instance;

  final InAppPurchase _plugin;
  final _details = <String, ProductDetails>{};

  @override
  Future<bool> isAvailable() => _plugin.isAvailable();

  @override
  Future<List<StoreProduct>> queryProducts(Set<String> ids) async {
    final response = await _plugin.queryProductDetails(ids);
    return [
      for (final product in response.productDetails)
        () {
          _details[product.id] = product;
          return StoreProduct(
            id: product.id,
            title: product.title,
            description: product.description,
            price: product.price,
          );
        }(),
    ];
  }

  @override
  Stream<List<PurchaseUpdate>> get updates =>
      _plugin.purchaseStream.map((list) => [for (final p in list) _map(p)]);

  @override
  Future<void> buy(StoreProduct product) async {
    final details = _details[product.id];
    if (details == null) throw StateError('Unknown product ${product.id}');
    await _plugin.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> restore() => _plugin.restorePurchases();

  @override
  Future<List<PurchaseUpdate>?> ownedPurchases() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    final response = await _plugin
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
        .queryPastPurchases();
    if (response.error != null) return null;
    return [for (final p in response.pastPurchases) _map(p)];
  }

  @override
  Future<void> complete(PurchaseUpdate update) async {
    if (update.token case final PurchaseDetails details) {
      await _plugin.completePurchase(details);
    }
  }

  static PurchaseUpdate _map(PurchaseDetails p) => PurchaseUpdate(
    productId: p.productID,
    // The Android plugin marks everything it restores as restored, a payment
    // that is still pending included.
    state: switch (p is GooglePlayPurchaseDetails &&
            p.billingClientPurchase.purchaseState ==
                PurchaseStateWrapper.pending
        ? PurchaseStatus.pending
        : p.status) {
      PurchaseStatus.pending => PurchaseState.pending,
      PurchaseStatus.purchased => PurchaseState.purchased,
      PurchaseStatus.restored => PurchaseState.restored,
      PurchaseStatus.canceled => PurchaseState.canceled,
      PurchaseStatus.error => PurchaseState.error,
    },
    needsCompletion: p.pendingCompletePurchase,
    token: p,
  );
}
