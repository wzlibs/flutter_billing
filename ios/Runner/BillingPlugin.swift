import Flutter
import UIKit
#if SWIFT_PACKAGE
import AppStoreBillingLibrary
#endif

@MainActor
@objc(BillingPlugin)
public class BillingPlugin: NSObject, FlutterPlugin {

    private var billingLibrary: AppStoreBillingLibrary?
    private var eventSink: FlutterEventSink?

    /// Set this before the Flutter engine starts (e.g. in AppDelegate)
    /// to enable Adjust revenue tracking.
    ///
    /// Example:
    /// ```swift
    /// BillingPlugin.adjustTracker = AdjustIapTracker(eventToken: "abc123")
    /// ```
    public nonisolated(unsafe) static var adjustTracker: AdjustIapTracker?

    // MARK: - Registration

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = BillingPlugin()

        let methodChannel = FlutterMethodChannel(
            name: "flutter_billing/billing",
            binaryMessenger: registrar.messenger()
        )
        registrar.addMethodCallDelegate(instance, channel: methodChannel)

        let eventChannel = FlutterEventChannel(
            name: "flutter_billing/purchase_updates",
            binaryMessenger: registrar.messenger()
        )
        eventChannel.setStreamHandler(instance)

        instance.billingLibrary = AppStoreBillingLibrary(adjustTracker: adjustTracker)
        instance.billingLibrary?.setPurchaseUpdateListener { [weak instance] update in
            instance?.emitUpdate(update)
        }
    }

    // MARK: - MethodCallHandler

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let lib = billingLibrary else {
            result(FlutterError(code: "NOT_INITIALIZED",
                                message: "BillingLibrary not initialized", details: nil))
            return
        }

        switch call.method {
        case "connect":
            Task {
                let connectionResult = await lib.connect()
                let value: String
                switch connectionResult {
                case .connected:    value = "connected"
                case .disconnected: value = "disconnected"
                case .failed:       value = "failed"
                }
                result(value)
            }

        case "queryProductDetailsAndPurchases":
            guard let args = call.arguments as? [String: Any],
                  let rawProducts = args["products"] as? [[String: String]] else {
                result(FlutterError(code: "INVALID_ARGUMENT",
                                    message: "products argument is required", details: nil))
                return
            }
            let products = rawProducts.compactMap { map -> BillingProduct? in
                guard let id = map["productId"], !id.isEmpty else { return nil }
                let type: BillingProductType = switch map["type"] {
                case "subs": .subs
                case "consumable": .consumable
                default: .nonConsumable
                }
                return BillingProduct(productId: id, type: type)
            }
            Task {
                let queryResult = await lib.queryProductDetailsAndPurchases(products: products)
                let detailsList = queryResult.productDetails.map { d -> [String: Any?] in
                    return [
                        "productId": d.productId,
                        "name": d.name,
                        "productType": d.productType,
                        "description": d.description,
                        "formattedPrice": d.getFormattedPrice().isEmpty ? nil : d.getFormattedPrice(),
                        "priceAmountMicros": d.getRecurringPriceAmountMicros(),
                        "priceCurrencyCode": d.getRecurringPriceCurrencyCode(),
                        "subscriptionPeriod": d.subscriptionPeriod
                    ]
                }
                let recordsList = queryResult.purchaseRecords.map { r -> [String: Any?] in
                    return [
                        "productId": r.productId,
                        "purchaseToken": r.purchaseToken,
                        "purchaseTime": r.purchaseTime,
                        "orderId": r.orderId,
                        "isPurchased": r.isPurchased,
                        "expirationTime": r.expirationTime
                    ]
                }
                result([
                    "productDetails": detailsList,
                    "purchaseRecords": recordsList
                ])
            }

        case "purchase":
            guard let args = call.arguments as? [String: Any],
                  let productId = args["productId"] as? String else {
                result(FlutterError(code: "INVALID_ARGUMENT",
                                    message: "productId is required", details: nil))
                return
            }
            lib.purchase(productId: productId)
            result(nil)

        case "restorePurchases":
            Task {
                await lib.restorePurchases()
                result(nil)
            }

        case "showManageSubscriptions":
            Task {
                await lib.showManageSubscriptions()
                result(nil)
            }

        case "endConnection":
            lib.endConnection()
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Helpers

    private func emitUpdate(_ update: PurchaseUpdate) {
        let map: [String: Any?]
        switch update {
        case .succeeded(let items):
            map = [
                "type": "succeeded",
                "items": items.map { item -> [String: Any?] in
                    return [
                        "record": [
                            "productId": item.record.productId,
                            "purchaseToken": item.record.purchaseToken,
                            "purchaseTime": item.record.purchaseTime,
                            "orderId": item.record.orderId,
                            "isPurchased": item.record.isPurchased,
                            "expirationTime": item.record.expirationTime
                        ] as [String: Any?],
                        "productDetail": item.productDetail.map { d -> [String: Any?] in
                            return [
                                "productId": d.productId,
                                "name": d.name,
                                "productType": d.productType,
                                "description": d.description,
                                "formattedPrice": d.getFormattedPrice(),
                                "priceAmountMicros": d.getRecurringPriceAmountMicros(),
                                "priceCurrencyCode": d.getRecurringPriceCurrencyCode()
                            ]
                        }
                    ]
                }
            ]
        case .alreadyOwned:
            map = ["type": "alreadyOwned"]
        case .userCanceled:
            map = ["type": "userCanceled"]
        case .pending:
            map = ["type": "pending"]
        case .error:
            map = ["type": "error"]
        }
        eventSink?(map)
    }
}

// MARK: - FlutterStreamHandler
extension BillingPlugin: FlutterStreamHandler {
    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }
}
