class PurchaseRecord {
  const PurchaseRecord({
    required this.productId,
    required this.purchaseToken,
    required this.purchaseTime,
    this.orderId,
    required this.isPurchased,
    this.expirationTime,
  });

  final String productId;
  final String purchaseToken;
  final int purchaseTime;
  final String? orderId;
  final bool isPurchased;

  /// Milliseconds since epoch. Null for one-time purchases.
  final int? expirationTime;

  factory PurchaseRecord.fromMap(Map<Object?, Object?> map) {
    return PurchaseRecord(
      productId: map['productId'] as String? ?? '',
      purchaseToken: map['purchaseToken'] as String? ?? '',
      purchaseTime: (map['purchaseTime'] as num?)?.toInt() ?? 0,
      orderId: map['orderId'] as String?,
      isPurchased: map['isPurchased'] as bool? ?? false,
      expirationTime: (map['expirationTime'] as num?)?.toInt(),
    );
  }

  @override
  String toString() =>
      'PurchaseRecord(productId: $productId, isPurchased: $isPurchased, orderId: $orderId)';
}
