@file:Suppress("INVISIBLE_MEMBER", "INVISIBLE_REFERENCE")
@file:OptIn(com.revenuecat.purchases.InternalRevenueCatAPI::class)

package com.emoji.battery.and.icon.changer

import android.content.Context
import android.net.Uri
import android.util.Log
import coil.request.ImageRequest
import coil.request.SuccessResult
import coil.size.Size
import com.revenuecat.purchases.Offerings
import com.revenuecat.purchases.Purchases
import com.revenuecat.purchases.PurchasesError
import com.revenuecat.purchases.common.workflows.WorkflowResolution
import com.revenuecat.purchases.interfaces.ReceiveOfferingsCallback
import com.revenuecat.purchases.ui.revenuecatui.paywalls.PaywallImageLoader
import com.revenuecat.purchases.utils.baseComponentsConfig
import com.revenuecat.purchases.utils.collectAssets
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeout
import kotlin.coroutines.resume

/** Await full-resolution assets in the exact cache used by RevenueCat's native painter.
 * Internal workflow/asset APIs are intentionally tied to the pinned Android SDK 10.29.0. */
class PaywallImagePreparation(private val context: Context, private val result: MethodChannel.Result) {
    fun start(offeringId: String) {
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
        scope.launch {
            var ready = false
            try {
                ready = withTimeout(8000) {
                    val purchases = Purchases.sharedInstance
                    val urls = mutableSetOf<Uri>()
                    // Workflow paywalls are not included in Offering.paywallComponents. Resolve their actual screens.
                    val resolution = purchases.resolveWorkflow(offeringId)
                    if (resolution is WorkflowResolution.Found) {
                        val workflow = purchases.awaitGetWorkflow(resolution.workflowId)
                        workflow.screens.values.forEach { screen ->
                            urls.addAll(screen.componentsConfig.base.collectAssets().imageUris)
                        }
                        Log.d("PaywallImages", "Resolved workflow ${workflow.id}; ${urls.size} image assets")
                    } else {
                        val offerings = suspendCancellableCoroutine<Offerings?> { continuation ->
                            purchases.getOfferings(object : ReceiveOfferingsCallback {
                                override fun onError(error: PurchasesError) {
                                    if (continuation.isActive) continuation.resume(null)
                                }
                                override fun onReceived(offerings: Offerings) {
                                    if (continuation.isActive) continuation.resume(offerings)
                                }
                            })
                        }
                        val offering = offerings?.all?.get(offeringId) ?: return@withTimeout false
                        offering.baseComponentsConfig()?.collectAssets()?.imageUris?.let(urls::addAll)
                        offering.paywall?.let { paywall ->
                            paywall.config.images.all.forEach { path ->
                                urls.add(Uri.parse(paywall.assetBaseURL.toString()).buildUpon().path(path).build())
                            }
                        }
                        // An unavailable workflow must not be mistaken for an image-free paywall.
                        if (urls.isEmpty() && resolution !is WorkflowResolution.NoWorkflow) return@withTimeout false
                    }
                    Log.d("PaywallImages", "Awaiting ${urls.size} full-resolution images for $offeringId")
                    val loader = PaywallImageLoader.get(context.applicationContext)
                    urls.map { uri ->
                        async {
                            loader.execute(ImageRequest.Builder(context.applicationContext)
                                .data(uri)
                                .size(Size.ORIGINAL)
                                .build()) is SuccessResult
                        }
                    }.awaitAll().all { it }
                }
            } catch (e: Exception) {
                Log.w("PaywallImages", "Image preparation unavailable: ${e.javaClass.simpleName}")
            } finally {
                Log.d("PaywallImages", "Image preparation ready=$ready")
                result.success(ready)
                scope.cancel()
            }
        }
    }
}
