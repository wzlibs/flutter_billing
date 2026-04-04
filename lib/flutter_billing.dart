/// Flutter Billing — a Flutter plugin for Google Play Billing and App Store
/// StoreKit 2.
///
/// Usage:
/// ```dart
/// import 'package:flutter_billing/flutter_billing.dart';
///
/// final billing = FlutterBilling();
/// await billing.connect();
///
/// final result = await billing.queryProductDetailsAndPurchases(myProducts);
/// billing.purchase('your_product_id');
/// ```
library;

export 'src/billing_products.dart';
export 'src/flutter_billing.dart';
export 'src/models/billing_product_detail.dart';
export 'src/models/billing_query_result.dart';
export 'src/models/purchase_record.dart';
export 'src/models/purchase_update.dart';
export 'src/models/purchased_item.dart';
