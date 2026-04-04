import 'billing_product_detail.dart';
import 'purchase_record.dart';

class BillingQueryResult {
  const BillingQueryResult({
    required this.productDetails,
    required this.purchaseRecords,
  });

  final List<BillingProductDetail> productDetails;
  final List<PurchaseRecord> purchaseRecords;

  factory BillingQueryResult.fromMap(Map<Object?, Object?> map) {
    final details = (map['productDetails'] as List<Object?>?) ?? [];
    final records = (map['purchaseRecords'] as List<Object?>?) ?? [];
    return BillingQueryResult(
      productDetails: details
          .map((e) => BillingProductDetail.fromMap(e as Map<Object?, Object?>))
          .toList(),
      purchaseRecords: records
          .map((e) => PurchaseRecord.fromMap(e as Map<Object?, Object?>))
          .toList(),
    );
  }
}
