import 'package:flutter/services.dart';

import 'billing_products.dart';
import 'models/billing_query_result.dart';
import 'models/purchase_update.dart';
import 'models/purchased_item.dart';

export 'billing_products.dart';
export 'models/billing_product_detail.dart';
export 'models/billing_query_result.dart';
export 'models/purchased_item.dart';
export 'models/purchase_record.dart';
export 'models/purchase_update.dart';

/// Flutter client for the native billing libraries (Google Play / App Store).
///
/// Usage:
/// ```dart
/// final billing = FlutterBilling();
/// await billing.connect();
/// final result = await billing.queryProductDetailsAndPurchases(defaultBillingProducts);
/// billing.purchase('yearly'); // result arrives via [purchaseUpdates]
/// ```
class FlutterBilling {
  static const _methodChannel = MethodChannel('flutter_billing/billing');
  static const _eventChannel = EventChannel('flutter_billing/purchase_updates');

  Stream<PurchaseUpdate>? _purchaseUpdatesStream;

  /// A broadcast stream that emits every [PurchaseUpdate] (succeeded, canceled,
  /// error, etc.). Subscribe before calling [purchase].
  Stream<PurchaseUpdate> get purchaseUpdates {
    _purchaseUpdatesStream ??= _eventChannel.receiveBroadcastStream().map(
      (event) =>
          PurchaseUpdate.fromMap(Map<Object?, Object?>.from(event as Map)),
    );
    return _purchaseUpdatesStream!;
  }

  /// Connects to the billing service. Must be called before any other method.
  /// Returns `"connected"`, `"disconnected"`, or `"failed"`.
  Future<String> connect() async {
    final result =
        await _methodChannel.invokeMethod<String>('connect') ?? 'failed';
    return result;
  }

  /// Queries product details and existing purchases for the given [products].
  Future<BillingQueryResult> queryProductDetailsAndPurchases(
    List<BillingProduct> products,
  ) async {
    final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
      'queryProductDetailsAndPurchases',
      {'products': products.map((p) => p.toMap()).toList()},
    );
    return BillingQueryResult.fromMap(result ?? {});
  }

  /// Launches the purchase flow for [productId]. The outcome is delivered
  /// asynchronously via [purchaseUpdates].
  Future<void> purchase(String productId) async {
    await _methodChannel.invokeMethod<void>('purchase', {
      'productId': productId,
    });
  }

  /// Restores previous purchases and returns the list of active purchased items.
  Future<List<PurchasedItem>> restorePurchases() async {
    final raw = await _methodChannel.invokeMethod<List<Object?>>('restorePurchases');
    return (raw ?? [])
        .whereType<Map<Object?, Object?>>()
        .map(PurchasedItem.fromMap)
        .toList();
  }

  /// Opens the subscription management page (iOS only; no-op on Android).
  Future<void> showManageSubscriptions() async {
    await _methodChannel.invokeMethod<void>('showManageSubscriptions');
  }

  /// Disconnects from the billing service. Call when done (e.g. in dispose).
  Future<void> endConnection() async {
    await _methodChannel.invokeMethod<void>('endConnection');
  }
}
