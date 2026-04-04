import 'purchase_record.dart';
import 'billing_product_detail.dart';

class PurchasedItem {
  const PurchasedItem({required this.record, this.productDetail});

  final PurchaseRecord record;
  final BillingProductDetail? productDetail;

  factory PurchasedItem.fromMap(Map<Object?, Object?> map) {
    return PurchasedItem(
      record: PurchaseRecord.fromMap(
        (map['record'] as Map<Object?, Object?>?) ?? {},
      ),
      productDetail: map['productDetail'] != null
          ? BillingProductDetail.fromMap(
              map['productDetail'] as Map<Object?, Object?>,
            )
          : null,
    );
  }
}
