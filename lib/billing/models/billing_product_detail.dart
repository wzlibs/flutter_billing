class BillingProductDetail {
  const BillingProductDetail({
    required this.productId,
    required this.name,
    required this.productType,
    required this.description,
    this.formattedPrice,
    this.priceAmountMicros,
    this.priceCurrencyCode,
    this.subscriptionPeriod,
  });

  final String productId;
  final String name;

  /// `"subs"` for subscriptions, `"inapp"` for one-time purchases.
  final String productType;
  final String description;

  /// Display price (intro price if available, otherwise base plan price).
  final String? formattedPrice;

  /// Price in micros (1 / 1,000,000 of the currency unit).
  final int? priceAmountMicros;

  final String? priceCurrencyCode;

  /// ISO 8601 billing period, e.g. `"P1M"`, `"P1W"`, `"P1Y"`. Null for in-app.
  final String? subscriptionPeriod;

  bool get isSubscription => productType == 'subs';

  factory BillingProductDetail.fromMap(Map<Object?, Object?> map) {
    return BillingProductDetail(
      productId: map['productId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      productType: map['productType'] as String? ?? '',
      description: map['description'] as String? ?? '',
      formattedPrice: map['formattedPrice'] as String?,
      priceAmountMicros: map['priceAmountMicros'] is int
          ? map['priceAmountMicros'] as int
          : (map['priceAmountMicros'] as num?)?.toInt(),
      priceCurrencyCode: map['priceCurrencyCode'] as String?,
      subscriptionPeriod: map['subscriptionPeriod'] as String?,
    );
  }

  @override
  String toString() =>
      'BillingProductDetail(productId: $productId, name: $name, '
      'price: $formattedPrice, period: $subscriptionPeriod)';
}
