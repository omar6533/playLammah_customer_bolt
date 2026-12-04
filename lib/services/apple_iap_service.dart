import '../config/store_flags.dart';
import 'package:trivia_game/l10n/app_language.dart';
import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Outcome of a purchase, reported to whoever is showing the store.
sealed class ApplePurchaseEvent {
  const ApplePurchaseEvent();
}

class ApplePurchaseSucceeded extends ApplePurchaseEvent {
  final String transactionId;
  final int gamesAdded;
  const ApplePurchaseSucceeded(this.transactionId, this.gamesAdded);
}

class ApplePurchaseCanceled extends ApplePurchaseEvent {
  const ApplePurchaseCanceled();
}

class ApplePurchaseFailed extends ApplePurchaseEvent {
  final String message;
  const ApplePurchaseFailed(this.message);
}

/// Buys game packages through Apple In-App Purchase on iOS.
///
/// Games are credited by the `redeemApplePurchase` Cloud Function after it
/// verifies Apple's signed transaction. A transaction is only finished once
/// that succeeds, so an interrupted purchase is redelivered by StoreKit on the
/// next launch and credited then.
class AppleIapService {
  AppleIapService._();
  static final AppleIapService instance = AppleIapService._();

  /// Apple requires In-App Purchase for digital goods inside the iOS app;
  /// the website keeps using Moyasar.
  static bool get isEnabled =>
      kAppleStoreBuild || (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  final _events = StreamController<ApplePurchaseEvent>.broadcast();
  Stream<ApplePurchaseEvent> get events => _events.stream;

  StreamSubscription<List<PurchaseDetails>>? _sub;

  void init() {
    if (!isEnabled || _sub != null) return;
    _sub = InAppPurchase.instance.purchaseStream.listen(
      (purchases) => purchases.forEach(_handle),
      onError: (e) => debugPrint('⚠️ IAP stream error: $e'),
    );
  }

  Future<Map<String, ProductDetails>> loadProducts(Set<String> ids) async {
    if (ids.isEmpty || !await InAppPurchase.instance.isAvailable()) return {};
    final response = await InAppPurchase.instance.queryProductDetails(ids);
    if (response.notFoundIDs.isNotEmpty) {
      debugPrint('⚠️ Products not found in App Store Connect: ${response.notFoundIDs}');
    }
    return {for (final p in response.productDetails) p.id: p};
  }

  Future<void> buy(ProductDetails product) async {
    final started = await InAppPurchase.instance.buyConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    if (!started) _events.add(ApplePurchaseFailed('تعذر بدء عملية الشراء'.tr));
  }

  Future<void> _handle(PurchaseDetails purchase) async {
    switch (purchase.status) {
      case PurchaseStatus.pending:
        return;
      case PurchaseStatus.canceled:
        _events.add(const ApplePurchaseCanceled());
        if (purchase.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(purchase);
        }
        return;
      case PurchaseStatus.error:
        _events.add(ApplePurchaseFailed(purchase.error?.message ?? 'فشلت عملية الشراء'.tr));
        if (purchase.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(purchase);
        }
        return;
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        await _redeem(purchase);
    }
  }

  Future<void> _redeem(PurchaseDetails purchase) async {
    // Without a signed-in user there's nobody to credit; StoreKit keeps the
    // transaction and delivers it again after the next launch.
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('redeemApplePurchase')
          .call({'jws': purchase.verificationData.serverVerificationData});
      final games = (result.data['games'] as num?)?.toInt() ?? 0;
      await InAppPurchase.instance.completePurchase(purchase);
      _events.add(ApplePurchaseSucceeded(purchase.purchaseID ?? '', games));
    } catch (e) {
      debugPrint('⚠️ Redeeming Apple purchase failed: $e');
      _events.add(ApplePurchaseFailed(
          'تم الدفع لكن تعذر إضافة الألعاب حالياً، سيتم إضافتها تلقائياً عند فتح التطبيق مرة أخرى'.tr));
    }
  }
}
