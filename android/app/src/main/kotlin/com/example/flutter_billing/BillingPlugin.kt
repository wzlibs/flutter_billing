package com.example.flutter_billing

import android.app.Activity
import com.src.billing_library.GooglePlayBillingLibrary
import com.src.billing_library.model.product.BillingProduct
import com.src.billing_library.model.product.BillingProductType
import com.src.billing_library.model.connection.BillingConnectionResult
import com.src.billing_library.model.purchase.PurchaseUpdate
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

class BillingPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware {

    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel

    private var billingLibrary: GooglePlayBillingLibrary? = null
    private var activity: Activity? = null
    private var eventSink: EventChannel.EventSink? = null
    private val scope = MainScope()

    // ── FlutterPlugin ──────────────────────────────────────────────────────────

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel = MethodChannel(binding.binaryMessenger, "flutter_billing/billing")
        methodChannel.setMethodCallHandler(this)

        eventChannel = EventChannel(binding.binaryMessenger, "flutter_billing/purchase_updates")
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                eventSink = sink
            }
            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })

        billingLibrary = GooglePlayBillingLibrary(binding.applicationContext)
        billingLibrary?.setPurchaseUpdateListener { update ->
            activity?.runOnUiThread { emitUpdate(update) }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        billingLibrary?.endConnection()
        billingLibrary = null
        scope.cancel()
    }

    // ── ActivityAware ──────────────────────────────────────────────────────────

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    // ── MethodCallHandler ──────────────────────────────────────────────────────

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val lib = billingLibrary ?: run {
            result.error("NOT_INITIALIZED", "BillingLibrary not initialized", null)
            return
        }

        when (call.method) {
            "connect" -> {
                scope.launch {
                    val connectionResult = lib.connect()
                    val value = when (connectionResult) {
                        is BillingConnectionResult.Connected -> "connected"
                        is BillingConnectionResult.Disconnected -> "disconnected"
                        is BillingConnectionResult.Failed -> "failed"
                    }
                    result.success(value)
                }
            }

            "queryProductDetailsAndPurchases" -> {
                val rawProducts = call.argument<List<Map<String, String>>>("products") ?: emptyList()
                val products = rawProducts.map { map ->
                    BillingProduct(
                        productId = map["productId"] ?: "",
                        type = when (map["type"]) {
                            "subs" -> BillingProductType.SUBS
                            "consumable" -> BillingProductType.CONSUMABLE
                            else -> BillingProductType.NON_CONSUMABLE
                        }
                    )
                }
                scope.launch {
                    val queryResult = lib.queryProductDetailsAndPurchases(products)
                    val detailsList = queryResult.productDetails.map { detail ->
                        val firstOffer = detail.subscriptionOfferDetails?.firstOrNull()
                        val firstPhase = firstOffer?.pricingPhases?.firstOrNull()
                        mapOf(
                            "productId" to detail.productId,
                            "name" to detail.name,
                            "productType" to detail.productType,
                            "description" to detail.description,
                            "formattedPrice" to (firstPhase?.formattedPrice
                                ?: detail.oneTimePurchaseOfferDetails?.formattedPrice),
                            "priceAmountMicros" to (firstPhase?.priceAmountMicros
                                ?: detail.oneTimePurchaseOfferDetails?.priceAmountMicros),
                            "priceCurrencyCode" to (firstPhase?.priceCurrencyCode
                                ?: detail.oneTimePurchaseOfferDetails?.priceCurrencyCode),
                            "subscriptionPeriod" to firstPhase?.billingPeriod
                        )
                    }
                    val recordsList = queryResult.purchaseRecords.map { record ->
                        mapOf(
                            "productId" to record.productId,
                            "purchaseToken" to record.purchaseToken,
                            "purchaseTime" to record.purchaseTime,
                            "orderId" to record.orderId,
                            "isPurchased" to record.isPurchased
                        )
                    }
                    result.success(mapOf(
                        "productDetails" to detailsList,
                        "purchaseRecords" to recordsList
                    ))
                }
            }

            "purchase" -> {
                val productId = call.argument<String>("productId") ?: run {
                    result.error("INVALID_ARGUMENT", "productId is required", null)
                    return
                }
                val currentActivity = activity ?: run {
                    result.error("NO_ACTIVITY", "No activity available", null)
                    return
                }
                // Purchase result comes asynchronously via the purchase update listener
                scope.launch {
                    // We need to query to get the cached BillingProductDetail
                    val detail = lib.queryProductDetailsAndPurchases(emptyList())
                        .productDetails.firstOrNull { it.productId == productId }
                    if (detail == null) {
                        result.error("PRODUCT_NOT_FOUND",
                            "Product $productId not found. Call queryProductDetailsAndPurchases first.", null)
                        return@launch
                    }
                    lib.purchase(currentActivity, detail)
                    result.success(null)
                }
            }

            "restorePurchases" -> {
                // No-op on Android; purchases are restored via queryProductDetailsAndPurchases
                result.success(null)
            }

            "showManageSubscriptions" -> {
                // No-op on Android (user goes to Play Store)
                result.success(null)
            }

            "endConnection" -> {
                lib.endConnection()
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    // ── Helpers ────────────────────────────────────────────────────────────────

    private fun emitUpdate(update: PurchaseUpdate) {
        val map: Map<String, Any?> = when (update) {
            is PurchaseUpdate.Succeeded -> mapOf(
                "type" to "succeeded",
                "items" to update.purchases.map { item ->
                    mapOf(
                        "record" to mapOf(
                            "productId" to item.record.productId,
                            "purchaseToken" to item.record.purchaseToken,
                            "purchaseTime" to item.record.purchaseTime,
                            "orderId" to item.record.orderId,
                            "isPurchased" to item.record.isPurchased
                        ),
                        "productDetail" to item.productDetail?.let { d ->
                            val firstOffer = d.subscriptionOfferDetails?.firstOrNull()
                            val firstPhase = firstOffer?.pricingPhases?.firstOrNull()
                            mapOf(
                                "productId" to d.productId,
                                "name" to d.name,
                                "productType" to d.productType,
                                "description" to d.description,
                                "formattedPrice" to (firstPhase?.formattedPrice
                                    ?: d.oneTimePurchaseOfferDetails?.formattedPrice),
                                "priceAmountMicros" to (firstPhase?.priceAmountMicros
                                    ?: d.oneTimePurchaseOfferDetails?.priceAmountMicros),
                                "priceCurrencyCode" to (firstPhase?.priceCurrencyCode
                                    ?: d.oneTimePurchaseOfferDetails?.priceCurrencyCode)
                            )
                        }
                    )
                }
            )
            is PurchaseUpdate.AlreadyOwned -> mapOf("type" to "alreadyOwned")
            is PurchaseUpdate.UserCanceled -> mapOf("type" to "userCanceled")
            is PurchaseUpdate.Error -> mapOf("type" to "error")
        }
        eventSink?.success(map)
    }
}
