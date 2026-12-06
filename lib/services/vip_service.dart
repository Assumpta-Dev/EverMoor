import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Product IDs — must match exactly what you create in Google Play Console.
class VipProducts {
  VipProducts._();
  static const String vipMonthly = 'evermoor_vip_monthly';
  static const String boostSpotlight = 'evermoor_boost_24h';
  static const Set<String> all = {vipMonthly, boostSpotlight};
}

class VipService {
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Call once from the widget that owns the paywall.
  void init(String myUid) {
    _sub = _iap.purchaseStream.listen(
      (purchases) => _handlePurchases(purchases, myUid),
      onError: (e) => debugPrint('IAP stream error: $e'),
    );
  }

  void dispose() => _sub?.cancel();

  Future<List<ProductDetails>> loadProducts() async {
    final available = await _iap.isAvailable();
    if (!available) return [];
    final response = await _iap.queryProductDetails(VipProducts.all);
    if (response.error != null) {
      debugPrint('IAP query error: ${response.error}');
    }
    return response.productDetails;
  }

  Future<void> buy(ProductDetails product) async {
    final param = PurchaseParam(productDetails: product);
    if (product.id == VipProducts.vipMonthly) {
      await _iap.buyNonConsumable(purchaseParam: param);
    } else {
      await _iap.buyConsumable(purchaseParam: param);
    }
  }

  void _handlePurchases(List<PurchaseDetails> purchases, String myUid) {
    for (final p in purchases) {
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        _grantEntitlement(p.productID, myUid);
        if (p.pendingCompletePurchase) _iap.completePurchase(p);
      } else if (p.status == PurchaseStatus.error) {
        debugPrint('Purchase error: ${p.error}');
      }
    }
  }

  Future<void> _grantEntitlement(String productId, String myUid) async {
    final ref =
        FirebaseFirestore.instance.collection('users').doc(myUid);
    if (productId == VipProducts.vipMonthly) {
      await ref.update({
        'isVip': true,
        'vipExpiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
      });
    } else if (productId == VipProducts.boostSpotlight) {
      await ref.update({
        'isBoosted': true,
        'boostExpiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(hours: 24)),
        ),
      });
    }
  }
}
