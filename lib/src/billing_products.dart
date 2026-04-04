enum BillingProductType {
  subs,
  consumable,
  nonConsumable;

  String get nativeValue {
    return switch (this) {
      subs => 'subs',
      consumable => 'consumable',
      nonConsumable => 'non_consumable',
    };
  }
}

class BillingProduct {
  const BillingProduct({required this.productId, required this.type});

  final String productId;
  final BillingProductType type;

  Map<String, String> toMap() => {
    'productId': productId,
    'type': type.nativeValue,
  };
}
