// lib/services/purchase_service.dart
//
// Cross-platform in-app purchases using `in_app_purchase`.
// Works for both Google Play Billing and Apple StoreKit out of the box.
//
// IMPORTANT: For real production, you must verify purchases server-side.
// This client-side flow is enough to unlock features locally; build a
// /verify endpoint that validates the receipt with Apple/Google before
// granting entitlement on the server.

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

class PurchaseService extends ChangeNotifier {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool _isPro = false;
  bool get isPro => _isPro;

  List<ProductDetails> _products = [];
  List<ProductDetails> get products => _products;

  bool _available = false;
  bool get available => _available;

  static const _kProKey = 'is_pro_user';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isPro = prefs.getBool(_kProKey) ?? false;

    _available = await _iap.isAvailable();
    if (!_available) {
      notifyListeners();
      return;
    }

    final response = await _iap.queryProductDetails(AppConfig.proProductIds);
    _products = response.productDetails;

    _sub = _iap.purchaseStream.listen(
      _handlePurchaseUpdates,
      onDone: () => _sub?.cancel(),
      onError: (e) => debugPrint('Purchase stream error: $e'),
    );

    // Restore previous purchases on launch
    await _iap.restorePurchases();
    notifyListeners();
  }

  Future<void> buy(ProductDetails product) async {
    final purchaseParam = PurchaseParam(productDetails: product);
    if (product.id == AppConfig.proLifetimeId) {
      await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    } else {
      // Subscriptions
      await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    }
  }

  Future<void> restore() => _iap.restorePurchases();

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      switch (p.status) {
        case PurchaseStatus.pending:
          // show loading UI in app
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (AppConfig.proProductIds.contains(p.productID)) {
            await _setPro(true);
          }
          if (p.pendingCompletePurchase) {
            await _iap.completePurchase(p);
          }
          break;
        case PurchaseStatus.error:
          debugPrint('Purchase error: ${p.error}');
          break;
        case PurchaseStatus.canceled:
          break;
      }
    }
    notifyListeners();
  }

  Future<void> _setPro(bool value) async {
    _isPro = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kProKey, value);
    notifyListeners();
  }

  /// DEBUG-ONLY override for testing without going through the store.
  Future<void> debugSetPro(bool value) async {
    if (kReleaseMode) return;
    await _setPro(value);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
