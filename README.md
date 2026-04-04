# flutter_billing

Flutter plugin for in-app purchases — Google Play Billing (Android) and App Store StoreKit 2 (iOS).

---

## Installation

### Dùng git submodule (khuyến nghị cho internal projects)

**1. Thêm submodule vào project:**
```bash
git submodule add https://github.com/wavez/flutter_billing.git packages/flutter_billing
```

**2. Khai báo trong `pubspec.yaml` của host app:**
```yaml
dependencies:
  flutter_billing:
    path: packages/flutter_billing
```

**3. Khi clone project khác về, init submodule:**
```bash
git submodule update --init --recursive
```

### Dùng git trực tiếp (không cần submodule)
```yaml
dependencies:
  flutter_billing:
    git:
      url: https://github.com/wavez/flutter_billing.git
      ref: main
```

---

## Setup

### Android

Add the `BILLING` permission to `AndroidManifest.xml`:

```xml
<uses-permission android:name="com.android.vending.BILLING"/>
```

### iOS

No additional setup required. StoreKit 2 is enabled automatically.

---

## Adjust Revenue Tracking (optional)

`AdjustIapTracker` tự động log doanh thu về Adjust cho cả lần mua đầu và các lần renew subscription.
Nếu không truyền tracker thì billing vẫn hoạt động bình thường, chỉ không track Adjust.

### Android

**1. Thêm Adjust SDK vào `app/build.gradle`:**

```groovy
dependencies {
    implementation 'com.adjust.sdk:adjust-android:5.+'
    implementation 'com.android.installreferrer:installreferrer:2.2'
}
```

**2. Trong `MainActivity.kt`, gọi trước `super.configureFlutterEngine`:**

```kotlin
import com.adjust.sdk.Adjust
import com.adjust.sdk.AdjustConfig
import com.src.billing_library.AdjustIapTracker
import com.wavez.flutter_billing.BillingPlugin

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        val config = AdjustConfig(this, "YOUR_APP_TOKEN", AdjustConfig.ENVIRONMENT_PRODUCTION)
        Adjust.onCreate(config)

        BillingPlugin.adjustTracker = AdjustIapTracker(applicationContext, "YOUR_EVENT_TOKEN")

        super.configureFlutterEngine(flutterEngine) // plugin đăng ký tại đây
    }
}
```

### iOS

**1. Adjust SDK được thêm tự động qua Swift Package Manager** (đã khai báo trong `Package.swift` của lib).
Không cần thêm thủ công.

**2. Trong `AppDelegate.swift`, init Adjust và inject tracker trước khi plugin đăng ký:**

```swift
import Adjust
import AppStoreBillingLibrary

@UIApplicationMain
class AppDelegate: FlutterAppDelegate {
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 1. Init Adjust SDK
        let config = ADJConfig(appToken: "YOUR_APP_TOKEN", environment: ADJEnvironmentProduction)
        Adjust.initSdk(config)

        // 2. Inject tracker — phải trước GeneratedPluginRegistrant.register
        BillingPlugin.adjustTracker = AdjustIapTracker(eventToken: "YOUR_EVENT_TOKEN")

        GeneratedPluginRegistrant.register(with: self)
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
}
```

> **Lưu ý:** Thứ tự quan trọng — tracker phải được set **trước** khi plugin đăng ký
> (`super.configureFlutterEngine` trên Android, `GeneratedPluginRegistrant.register` trên iOS).

---

## Usage

### 1. Import

```dart
import 'package:flutter_billing/flutter_billing.dart';
```

### 2. Define your products

Each app defines its own product IDs — do **not** hardcode them in the lib.

```dart
final myProducts = [
  const BillingProduct(productId: 'premium_monthly',  type: BillingProductType.subs),
  const BillingProduct(productId: 'premium_yearly',   type: BillingProductType.subs),
  const BillingProduct(productId: 'coin_pack_100',    type: BillingProductType.consumable),
];
```

### 3. Connect and query

```dart
final billing = FlutterBilling();

await billing.connect();

final result = await billing.queryProductDetailsAndPurchases(myProducts);

// Product details (price, name, period…)
final List<BillingProductDetail> products = result.productDetails;

// Active purchase records — use this to check VIP / premium status
final List<PurchaseRecord> records = result.purchaseRecords;
final bool isVip = records.isNotEmpty;
```

### 4. Listen for purchase updates

Subscribe **before** calling `purchase()`.

```dart
late StreamSubscription<PurchaseUpdate> _sub;

_sub = billing.purchaseUpdates.listen((update) {
  switch (update) {
    case PurchaseSucceeded(:final items):
      // Grant access — items contains the purchased products
    case PurchaseAlreadyOwned():
      // User already has this product
    case PurchaseUserCanceled():
      // User dismissed the payment sheet — no action needed
    case PurchasePending():
      // Payment is pending (e.g. parental approval) — do not grant access yet
    case PurchaseError():
      // Something went wrong — show an error message
  }
});
```

### 5. Trigger a purchase

```dart
await billing.purchase('premium_monthly');
// Result arrives via purchaseUpdates stream
```

### 6. Restore purchases (iOS)

```dart
await billing.restorePurchases();
```

### 7. Open subscription management (iOS)

```dart
await billing.showManageSubscriptions();
```

### 8. Disconnect

```dart
@override
void dispose() {
  _sub.cancel();
  billing.endConnection();
  super.dispose();
}
```

---

## Models

| Class | Description |
|---|---|
| `BillingProduct` | Input: product ID + type (subs / consumable / nonConsumable) |
| `BillingProductDetail` | Product metadata: name, price, currency, subscription period |
| `BillingQueryResult` | Result of `queryProductDetailsAndPurchases` |
| `PurchaseRecord` | Active purchase: productId, token, time, expiration |
| `PurchasedItem` | Returned on `PurchaseSucceeded`: record + product detail |
| `PurchaseUpdate` | Sealed class: Succeeded / AlreadyOwned / UserCanceled / Pending / Error |

### `PurchaseRecord` fields

| Field | Type | Description |
|---|---|---|
| `productId` | `String` | Product identifier |
| `purchaseToken` | `String` | Token for server-side verification |
| `purchaseTime` | `int` | Milliseconds since epoch |
| `orderId` | `String?` | Order ID (Android) or transaction ID (iOS) |
| `isPurchased` | `bool` | `true` if purchase is confirmed |
| `expirationTime` | `int?` | Subscription expiry in ms. `null` for one-time purchases |

### `BillingProductDetail` fields

| Field | Type | Description |
|---|---|---|
| `productId` | `String` | Product identifier |
| `name` | `String` | Localized product name |
| `formattedPrice` | `String?` | Display price (e.g. `"$4.99"`) |
| `priceAmountMicros` | `int?` | Price in micros (÷ 1,000,000 = actual price) |
| `priceCurrencyCode` | `String?` | ISO 4217 code (e.g. `"USD"`) |
| `subscriptionPeriod` | `String?` | ISO 8601 period: `P1W` / `P1M` / `P1Y` |
| `isSubscription` | `bool` | `true` if `productType == "subs"` |

