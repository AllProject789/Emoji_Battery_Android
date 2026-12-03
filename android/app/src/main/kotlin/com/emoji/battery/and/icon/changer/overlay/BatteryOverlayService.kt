package com.emoji.battery.and.icon.changer.overlay

import android.accessibilityservice.AccessibilityService
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.PixelFormat
import android.media.AudioManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent

/**
 * Draws the custom status bar over the system one using a TYPE_ACCESSIBILITY_OVERLAY window
 * (no SYSTEM_ALERT_WINDOW permission needed). Enabled by the user in
 * Settings → Accessibility → Emoji Battery.
 *
 * Config comes from OverlayStore (written by Flutter through OverlayChannel); call [refresh]
 * after changing it.
 */
class BatteryOverlayService : AccessibilityService() {

    companion object {
        /** Live instance while the service is connected (for instant refresh from Flutter). */
        @Volatile
        var instance: BatteryOverlayService? = null
            private set

        fun refresh() {
            instance?.let { it.mainHandler.post { it.applyFromStore() } }
        }

        /** True while the app's Sticker screen is open (it draws the draft itself). */
        @Volatile
        var stickerEditing = false

        /** Temporary only: accessibility windows must not cover the app's full-screen ads. */
        @Volatile
        private var fullScreenAdShowing = false

        fun setFullScreenAdShowing(showing: Boolean) {
            fullScreenAdShowing = showing
            instance?.updateVisibility()
        }

        /** Draft payload JSON while the app's Dynamic Island screen is open (drawn instead of the saved one). */
        @Volatile
        var islandPreview: String? = null

        fun isEnabled(ctx: Context): Boolean {
            val enabled = Settings.Secure.getString(
                ctx.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            ) ?: return false
            val me = "${ctx.packageName}/${BatteryOverlayService::class.java.name}"
            return enabled.split(':').any { it.equals(me, ignoreCase = true) }
        }
    }

    private val mainHandler by lazy { android.os.Handler(mainLooper) }
    private var windowManager: WindowManager? = null
    private var view: StatusBarOverlayView? = null
    private var networkWatch: Any? = null
    private var stickerView: StickerOverlayView? = null
    private var petView: PetOverlayView? = null
    private var islandView: IslandOverlayView? = null
    private var foregroundPkg: String? = null

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_POWER_CONNECTED) {
                islandView?.onPowerConnected()
                return
            }
            if (intent.action == Intent.ACTION_BATTERY_CHANGED) {
                val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
                val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                if (level >= 0 && scale > 0) islandView?.batteryLevel = level / scale.toFloat()
            }
            val v = view ?: return
            when (intent.action) {
                Intent.ACTION_BATTERY_CHANGED -> {
                    val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
                    val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                    if (level >= 0 && scale > 0) v.batteryLevel = level / scale.toFloat()
                    val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
                    v.charging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                        status == BatteryManager.BATTERY_STATUS_FULL
                }
                Intent.ACTION_TIME_TICK, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> {
                    v.dataLabel = NetworkType.label(context)
                    v.invalidate()
                }
                Intent.ACTION_AIRPLANE_MODE_CHANGED -> v.airplaneOn = readAirplane()
                AudioManager.RINGER_MODE_CHANGED_ACTION -> v.silentOn = readSilent()
                ConnectivityManager.CONNECTIVITY_ACTION -> {
                    v.wifiOn = readWifi()
                    v.dataLabel = NetworkType.label(context)
                }
            }
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_BATTERY_CHANGED)
            addAction(Intent.ACTION_POWER_CONNECTED)
            addAction(Intent.ACTION_TIME_TICK)
            addAction(Intent.ACTION_TIME_CHANGED)
            addAction(Intent.ACTION_TIMEZONE_CHANGED)
            addAction(Intent.ACTION_AIRPLANE_MODE_CHANGED)
            addAction(AudioManager.RINGER_MODE_CHANGED_ACTION)
            @Suppress("DEPRECATION")
            addAction(ConnectivityManager.CONNECTIVITY_ACTION)
        }
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(receiver, filter)
        }
        networkWatch = NetworkType.watch(this) { view?.dataLabel = NetworkType.label(this) }
        applyFromStore()
        kickFirstFrames()
        PermissionReturn.onServiceConnected(this)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        // Ignore our own overlay / system UI flicker; track real foreground apps only.
        if (pkg == "com.android.systemui") return
        if (pkg != foregroundPkg) {
            foregroundPkg = pkg
            updateVisibility()
        }
    }

    override fun onInterrupt() = Unit

    override fun onUnbind(intent: Intent?): Boolean {
        removeView()
        removeStickerView()
        removePetView()
        removeIslandView()
        runCatching { unregisterReceiver(receiver) }
        NetworkType.unwatch(networkWatch)
        networkWatch = null
        instance = null
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        NetworkType.unwatch(networkWatch)
        networkWatch = null
        removeView()
        removeStickerView()
        removePetView()
        removeIslandView()
        instance = null
        super.onDestroy()
    }

    /**
     * HyperOS (Redmi) kills the app on swipe-away and Android restarts this service ~1 s later. The re-added windows
     * were marked visible but their first frame often did not reach the screen until the user touched the display.
     * For the first seconds after (re)connecting, redraw and re-layout every overlay window so the frame is pushed out.
     */
    private fun kickFirstFrames() {
        for (delay in longArrayOf(300, 800, 1500, 3000)) {
            mainHandler.postDelayed({
                if (instance !== this) return@postDelayed
                listOfNotNull(view, stickerView, petView, islandView).forEach { v ->
                    v.invalidate()
                    (v.layoutParams as? WindowManager.LayoutParams)?.let { lp ->
                        runCatching { windowManager?.updateViewLayout(v, lp) }
                    }
                }
            }, delay)
        }
    }

    // ── Overlay window ──────────────────────────────────────────────────────
    private fun applyFromStore() {
        if (!OverlayStore.enabled(this)) {
            removeView()
            removeStickerView()
            removePetView()
            removeIslandView()
            return
        }
        val render = OverlayRender(OverlayStore.payload(this))
        updateStickers(render)
        updatePets(render)
        val v = view ?: addView()
        v.gesturesEnabled = OverlayStore.gestures(this).enabled
        v.onGesture = ::runGesture
        v.render = render
        v.airplaneOn = readAirplane()
        v.silentOn = readSilent()
        v.wifiOn = readWifi()
        v.dataLabel = NetworkType.label(this)
        updateLayoutHeight(render)
        updateIsland(render) // after the bar window → drawn on top of it
        updateVisibility()
    }

    private fun statusBarHeightPx(): Int {
        val id = resources.getIdentifier("status_bar_height", "dimen", "android")
        return if (id > 0) resources.getDimensionPixelSize(id) else (24 * resources.displayMetrics.density).toInt()
    }

    private fun overlayHeight(render: OverlayRender): Int {
        val wanted = (render.heightDp * resources.displayMetrics.density).toInt()
        // Never smaller than the real status bar (it must fully cover the system icons).
        return maxOf(statusBarHeightPx(), wanted)
    }

    private fun params(height: Int) = WindowManager.LayoutParams(
        WindowManager.LayoutParams.MATCH_PARENT,
        height,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
        PixelFormat.TRANSLUCENT,
    ).apply {
        gravity = Gravity.TOP or Gravity.START
        if (Build.VERSION.SDK_INT >= 28) {
            layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
    }

    private fun addView(): StatusBarOverlayView {
        val v = StatusBarOverlayView(this)
        // Seed battery state immediately (sticky broadcast).
        registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))?.let { receiver.onReceive(this, it) }
        windowManager?.addView(v, params(statusBarHeightPx()))
        view = v
        registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))?.let { receiver.onReceive(this, it) }
        return v
    }

    private fun updateLayoutHeight(render: OverlayRender) {
        val v = view ?: return
        val lp = v.layoutParams as? WindowManager.LayoutParams ?: return
        val h = overlayHeight(render)
        val flags = if (v.gesturesEnabled) lp.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE.inv()
            else lp.flags or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
        if (lp.height != h || lp.flags != flags) {
            lp.flags = flags
            lp.height = h
            windowManager?.updateViewLayout(v, lp)
        }
    }

    private fun removeView() {
        view?.let { runCatching { windowManager?.removeView(it) } }
        view = null
    }

    // ── Sticker layer (full screen, never touchable) ───────────────────────
    private fun updateStickers(render: OverlayRender) {
        if (render.stickers.isEmpty() || stickerEditing) {
            removeStickerView()
            return
        }
        val sv = stickerView ?: StickerOverlayView(this).also { v ->
            val lp = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                if (Build.VERSION.SDK_INT >= 28) {
                    layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                }
            }
            runCatching { windowManager?.addView(v, lp) }
            stickerView = v
        }
        sv.stickers = render.stickers
    }

    private fun removeStickerView() {
        stickerView?.let { runCatching { windowManager?.removeView(it) } }
        stickerView = null
    }

    // ── Pet On Screen (bottom strip above the nav bar, never touchable) ──────
    private fun updatePets(render: OverlayRender) {
        if (render.pets.isEmpty()) {
            removePetView()
            return
        }
        val density = resources.displayMetrics.density
        // 1.25x only covered standing/hop poses; the JUMP action arcs up to 0.9x the pet's own
        // height above the ground, so the window needs real headroom or the top of the jump (and
        // the drawable's own height above its anchor) gets clipped by the window edge.
        val stripHeight = (render.petSizeDp * 2.2f * density).toInt()
        val pv = petView ?: PetOverlayView(this).also { v ->
            val lp = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                stripHeight,
                WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.BOTTOM or Gravity.START
                // Gravity.BOTTOM is already measured from the top of the nav bar here; adding its
                // height again floated the pets ~48dp above the dock. The reference app's pets
                // walk right on that edge.
                y = (4 * density).toInt()
            }
            runCatching { windowManager?.addView(v, lp) }
            petView = v
        }
        (pv.layoutParams as? WindowManager.LayoutParams)?.let { lp ->
            if (lp.height != stripHeight) {
                lp.height = stripHeight
                runCatching { windowManager?.updateViewLayout(pv, lp) }
            }
        }
        pv.sizeDp = render.petSizeDp
        pv.pets = render.pets
    }

    private fun removePetView() {
        petView?.let { runCatching { windowManager?.removeView(it) } }
        petView = null
    }

    // ── Dynamic Island (top strip over the camera, never touchable) ─────────
    private fun updateIsland(saved: OverlayRender) {
        val preview = islandPreview?.let { runCatching { org.json.JSONObject(it) }.getOrNull() }
        val render = preview?.let { OverlayRender(it) } ?: saved
        if (render.island == null) {
            removeIslandView()
            return
        }
        val h = IslandOverlayView.windowHeightPx(render, resources.displayMetrics.density)
        val iv = islandView ?: IslandOverlayView(this).also { v ->
            val lp = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                h,
                WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                if (Build.VERSION.SDK_INT >= 28) {
                    layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                }
            }
            runCatching { windowManager?.addView(v, lp) }
            islandView = v
            registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))?.let { receiver.onReceive(this, it) }
        }
        (iv.layoutParams as? WindowManager.LayoutParams)?.let { lp ->
            if (lp.height != h) {
                lp.height = h
                runCatching { windowManager?.updateViewLayout(iv, lp) }
            }
        }
        iv.render = render
        iv.forceCharging = preview?.optBoolean("previewCharging", false) == true
    }

    private fun removeIslandView() {
        islandView?.let { runCatching { windowManager?.removeView(it) } }
        islandView = null
    }

    private fun updateVisibility() {
        val hidden = fullScreenAdShowing ||
            (foregroundPkg != null && OverlayStore.notAllowed(this).contains(foregroundPkg))
        view?.visibility = if (hidden) View.GONE else View.VISIBLE
        stickerView?.visibility = if (hidden) View.GONE else View.VISIBLE
        petView?.visibility = if (hidden) View.GONE else View.VISIBLE
        islandView?.visibility = if (hidden) View.GONE else View.VISIBLE
    }

    private fun runGesture(gesture: String) {
        val settings = OverlayStore.gestures(this)
        if (!settings.enabled || !OverlayStore.enabled(this)) return
        val action = settings.action(gesture)
        val success = runCatching {
            when (action) {
                "none" -> true
                "open_app" -> {
                    val pkg = settings.app(gesture) ?: return@runCatching false
                    val intent = packageManager.getLaunchIntentForPackage(pkg) ?: return@runCatching false
                    startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); true
                }
                else -> {
                    val global = when (action) {
                        "back" -> GLOBAL_ACTION_BACK
                        "home" -> GLOBAL_ACTION_HOME
                        "recents" -> GLOBAL_ACTION_RECENTS
                        "notifications" -> GLOBAL_ACTION_NOTIFICATIONS
                        "quick_settings" -> GLOBAL_ACTION_QUICK_SETTINGS
                        "power" -> GLOBAL_ACTION_POWER_DIALOG
                        "lock" -> if (Build.VERSION.SDK_INT >= 28) GLOBAL_ACTION_LOCK_SCREEN else return@runCatching false
                        else -> return@runCatching false
                    }
                    performGlobalAction(global)
                }
            }
        }.getOrDefault(false)
        android.util.Log.d("BatteryGesture", "$gesture: $action success=$success")
        if (!success) android.widget.Toast.makeText(this, com.emoji.battery.and.icon.changer.R.string.gesture_failed,
            android.widget.Toast.LENGTH_SHORT).show()
    }

    // ── System state ────────────────────────────────────────────────────────
    // All system reads are guarded: an OEM SecurityException must never crash the overlay.
    private fun readAirplane() = runCatching {
        Settings.Global.getInt(contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) != 0
    }.getOrDefault(false)

    private fun readSilent() = runCatching {
        val am = getSystemService(AUDIO_SERVICE) as AudioManager
        am.ringerMode != AudioManager.RINGER_MODE_NORMAL
    }.getOrDefault(false)

    private fun readWifi() = runCatching {
        val cm = getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager
        cm.getNetworkCapabilities(cm.activeNetwork)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ?: false
    }.getOrDefault(true)
}
