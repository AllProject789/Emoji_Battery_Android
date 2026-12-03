package com.emoji.battery.and.icon.changer

import com.emoji.battery.and.icon.changer.notifications.RecurringReminder
import android.content.Intent
import android.provider.Settings
import com.emoji.battery.and.icon.changer.ads.LayoutNativeAdFactory
import com.emoji.battery.and.icon.changer.overlay.BatteryOverlayService
import com.emoji.battery.and.icon.changer.overlay.NetworkType
import com.emoji.battery.and.icon.changer.overlay.OverlayStore
import com.emoji.battery.and.icon.changer.overlay.PermissionReturn
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

/**
 * Hosts the `battery_overlay` MethodChannel (Dart side: lib/app/data/services/overlay_service.dart).
 */
class MainActivity : FlutterFragmentActivity() {
    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, LayoutNativeAdFactory.SMALL)
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, LayoutNativeAdFactory.COLLAPSIBLE)
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, LayoutNativeAdFactory.MEDIA)
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, LayoutNativeAdFactory.BOTTOM)
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, LayoutNativeAdFactory.LARGE)
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, LayoutNativeAdFactory.FULL)
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, LayoutNativeAdFactory.COMPACT)
        super.cleanUpFlutterEngine(flutterEngine)
    }


    /** Launcher shortcut that started the app (res/xml/shortcuts.xml): "explore" / "uninstall"; consumed once. */
    private var launchAction: String? = null
    private var overlayChannel: MethodChannel? = null

    private fun shortcutName(intent: Intent?): String? = when (intent?.action) {
        ACTION_UNINSTALL -> "uninstall"
        ACTION_EXPLORE -> "explore"
        RecurringReminder.ACTION_OPEN -> "reminder"
        else -> null
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        applyWhiteNavigationBar()
        // A recreated activity replays the old intent: only a fresh start counts.
        if (savedInstanceState == null) launchAction = shortcutName(intent)
    }

    /** The app was already running when a shortcut was used: tell Dart right away. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        shortcutName(intent)?.let { overlayChannel?.invokeMethod("launchAction", it) }
    }

    companion object {
        private const val ACTION_UNINSTALL = "com.emoji.battery.and.icon.changer.action.UNINSTALL"
        private const val ACTION_EXPLORE = "com.emoji.battery.and.icon.changer.action.EXPLORE"
    }

    /** White system navigation bar with dark icons, also on the first frame / when the OS is in dark mode. */
    private fun applyWhiteNavigationBar() {
        window.navigationBarColor = android.graphics.Color.WHITE
        if (android.os.Build.VERSION.SDK_INT >= 26) {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility =
                window.decorView.systemUiVisibility or android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR
        }
    }

    override fun onResume() {
        super.onResume()
        applyWhiteNavigationBar()
        // Returning without enabling cancels the one-shot handoff as well.
        PermissionReturn.cancel(this)
        RecurringReminder.resumed(this)
    }

    override fun onStop() {
        super.onStop()
        RecurringReminder.stopped(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "battery_retention")
            .setMethodCallHandler { call, result ->
                if (call.method == "configure") {
                    runCatching { RecurringReminder.configure(this, call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()) }
                        .onSuccess { result.success(it) }
                        .onFailure { result.error("recurring_reminder", it.message, null) }
                } else result.notImplemented()
            }
        // Reference-style native ad layouts (ids must match NativeStyle.factoryId in Dart).
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, LayoutNativeAdFactory.SMALL, LayoutNativeAdFactory(this, R.layout.native_ad_small),
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, LayoutNativeAdFactory.COLLAPSIBLE, LayoutNativeAdFactory(this, R.layout.native_ad_collapsible),
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, LayoutNativeAdFactory.MEDIA, LayoutNativeAdFactory(this, R.layout.native_ad_media),
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, LayoutNativeAdFactory.BOTTOM, LayoutNativeAdFactory(this, R.layout.native_ad_bottom),
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, LayoutNativeAdFactory.LARGE, LayoutNativeAdFactory(this, R.layout.native_ad_large),
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, LayoutNativeAdFactory.FULL, LayoutNativeAdFactory(this, R.layout.native_ad_full),
        )
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine, LayoutNativeAdFactory.COMPACT, LayoutNativeAdFactory(this, R.layout.native_ad_compact),
        )
        overlayChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "battery_overlay")
        overlayChannel!!
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeLaunchAction" -> {
                        result.success(launchAction)
                        launchAction = null
                    }
                    "openAppSettings" -> {
                        try {
                            startActivity(
                                Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    android.net.Uri.parse("package:$packageName"),
                                ),
                            )
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "collapseNativeAd" -> result.success(
                        (call.arguments as? String)?.let { LayoutNativeAdFactory.collapse(it) } ?: false,
                    )
                    "waitForPaywallFrame" -> PaywallFrameWaiter(window.decorView, result).start()
                    "preparePaywallImages" -> PaywallImagePreparation(this, result).start(call.arguments as String)
                    "hidePaywallView" -> {
                        hidePaywallViews(window.decorView)
                        result.success(true)
                    }
                    "isServiceEnabled" -> result.success(BatteryOverlayService.isEnabled(this))
                    "needsBackgroundSetup" -> result.success(BackgroundSettings.needsSetup())
                    "autostartAllowed" -> result.success(BackgroundSettings.autostartAllowed(this))
                    "openBackgroundSettings" -> result.success(BackgroundSettings.open(this))
                    "openAccessibilitySettings" -> {
                        PermissionReturn.arm(this)
                        try {
                            // Ask Settings to highlight our service row (supported by AOSP-based settings).
                            val key = android.content.ComponentName(this, BatteryOverlayService::class.java)
                                .flattenToString()
                            val args = android.os.Bundle().apply { putString(":settings:fragment_args_key", key) }
                            startActivity(
                                Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                                    // Fresh Settings instance: a reused (brought-to-front) one ignores the highlight key.
                                    .addFlags(
                                        Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK or
                                            Intent.FLAG_ACTIVITY_NO_HISTORY,
                                    )
                                    .putExtra(":settings:fragment_args_key", key)
                                    .putExtra(":settings:show_fragment_args", args),
                            )
                            result.success(true)
                        } catch (error: Exception) {
                            PermissionReturn.cancel(this)
                            result.error("settings_unavailable", error.message, null)
                        }
                    }
                    "applyConfig" -> {
                        OverlayStore.setPayload(this, call.arguments as String)
                        BatteryOverlayService.refresh()
                        result.success(true)
                    }
                    "setGestures" -> {
                        OverlayStore.setGestures(this, call.arguments as String)
                        BatteryOverlayService.refresh()
                        result.success(true)
                    }
                    "listLaunchableApps" -> {
                        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
                        @Suppress("DEPRECATION")
                        val apps = packageManager.queryIntentActivities(intent, 0)
                            .map { mapOf("package" to it.activityInfo.packageName,
                                "label" to it.loadLabel(packageManager).toString()) }
                            .distinctBy { it["package"] }.sortedBy { it["label"]?.lowercase() }
                        result.success(apps)
                    }
                    "networkType" -> result.success(NetworkType.label(this))
                    "previewIsland" -> {
                        BatteryOverlayService.islandPreview = call.arguments as String?
                        BatteryOverlayService.refresh()
                        result.success(true)
                    }
                    "setStickerEditing" -> {
                        BatteryOverlayService.stickerEditing = call.arguments as Boolean
                        BatteryOverlayService.refresh()
                        result.success(true)
                    }
                    "setFullScreenAdShowing" -> {
                        BatteryOverlayService.setFullScreenAdShowing(call.arguments as Boolean)
                        result.success(true)
                    }
                    "getAppIcon" -> {
                        val pkg = call.arguments as String
                        Thread {
                            val bytes = runCatching {
                                val d = packageManager.getApplicationIcon(pkg)
                                val size = 96
                                val bmp = android.graphics.Bitmap.createBitmap(size, size, android.graphics.Bitmap.Config.ARGB_8888)
                                val c = android.graphics.Canvas(bmp)
                                d.setBounds(0, 0, size, size)
                                d.draw(c)
                                val out = java.io.ByteArrayOutputStream()
                                bmp.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, out)
                                out.toByteArray()
                            }.getOrNull()
                            runOnUiThread { result.success(bytes) }
                        }.start()
                    }
                    "setEnabled" -> {
                        OverlayStore.setEnabled(this, call.arguments as Boolean)
                        BatteryOverlayService.refresh()
                        result.success(true)
                    }
                    "setNotAllowedApps" -> {
                        @Suppress("UNCHECKED_CAST")
                        OverlayStore.setNotAllowed(this, (call.arguments as? List<String>) ?: emptyList())
                        BatteryOverlayService.refresh()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Paywall closing: hide RevenueCat's native view so its teardown resize is never seen. */
    private fun hidePaywallViews(view: android.view.View) {
        if (view.javaClass.name == "com.revenuecat.purchases.ui.revenuecatui.views.PaywallView") {
            view.visibility = android.view.View.INVISIBLE
            return
        }
        if (view is android.view.ViewGroup) {
            for (i in 0 until view.childCount) hidePaywallViews(view.getChildAt(i))
        }
    }
}
