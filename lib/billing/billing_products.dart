import 'dart:io';

/// Product IDs for Android (Google Play).
class AndroidBillingProducts {
  AndroidBillingProducts._();

  static const yearly = 'yearly';
  static const monthly = 'monthly';
  static const weekly = 'weekly';
  static const discount30 = 'discount_30';
  static const monthlyDiscount25 = 'monthly_discount_25';
  static const yearlyDiscount25 = 'yearly_discount_25';
}

/// Product IDs for iOS (App Store).
class IosBillingProducts {
  IosBillingProducts._();

  static const productMonthly = 'premium_monthly';
  static const trialWeek = 'trial_weekly_premium';
  static const trialYear = 'premium_yearly';
  static const productWeek = 'premium_weekly';
  static const productYearDiscount = 'yearly_discount';
  static const productYear = 'a01_premium_user_year';
}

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

/// Returns the default list of products for the current platform.
List<BillingProduct> get defaultBillingProducts {
  if (Platform.isAndroid) {
    return [
      const BillingProduct(
        productId: AndroidBillingProducts.yearly,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: AndroidBillingProducts.monthly,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: AndroidBillingProducts.weekly,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: AndroidBillingProducts.discount30,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: AndroidBillingProducts.monthlyDiscount25,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: AndroidBillingProducts.yearlyDiscount25,
        type: BillingProductType.subs,
      ),
    ];
  } else {
    return [
      const BillingProduct(
        productId: IosBillingProducts.productMonthly,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: IosBillingProducts.trialWeek,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: IosBillingProducts.trialYear,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: IosBillingProducts.productWeek,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: IosBillingProducts.productYearDiscount,
        type: BillingProductType.subs,
      ),
      const BillingProduct(
        productId: IosBillingProducts.productYear,
        type: BillingProductType.subs,
      ),
    ];
  }
}
