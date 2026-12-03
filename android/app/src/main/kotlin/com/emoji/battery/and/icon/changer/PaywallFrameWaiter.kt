package com.emoji.battery.and.icon.changer

import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.graphics.Rect
import android.view.View
import android.view.ViewGroup
import android.view.ViewTreeObserver
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/** Reveal RevenueCat only after its full-width layout is stable and a frame has been committed. */
class PaywallFrameWaiter(private val root: View, private val result: MethodChannel.Result) {
    private val handler = Handler(Looper.getMainLooper())
    private val deadline = SystemClock.uptimeMillis() + 8000
    private var finished = false
    private var drawing = false
    private var target: ViewGroup? = null
    private var observer: ViewTreeObserver? = null
    private var stableFrames = 0
    private var lastWidth = 0
    private var lastHeight = 0
    private var stableSince = 0L
    private var foundAt = 0L
    private val drawListener = ViewTreeObserver.OnDrawListener {
        val view = target
        if (!finished && !drawing && view != null && view.isShown) {
            // Compose/platform views can draw an intermediate narrow layout before receiving final constraints.
            // Wait for the actual window width and several unchanged layout frames; a nonzero width is not enough.
            val fullWidth = root.width > 0 && kotlin.math.abs(view.width - root.width) <= 2
            // Some ROMs (Xiaomi HyperOS) keep a layout request pending inside RevenueCat's view forever although its
            // size never changes: honour "pending" only for the first moments, then trust the stable size.
            val pendingMatters = SystemClock.uptimeMillis() - foundAt < PENDING_GRACE_MS
            val laidOut = view.height > 0 && view.childCount > 0 && !(pendingMatters && layoutPending(view))
            stableFrames = if (fullWidth && laidOut && view.width == lastWidth && view.height == lastHeight) {
                stableFrames + 1
            } else { 0 }
            if (stableFrames == 0) stableSince = SystemClock.uptimeMillis()
            lastWidth = view.width
            lastHeight = view.height
            if (stableFrames < 2 || SystemClock.uptimeMillis() - stableSince < 500) {
                view.postInvalidateOnAnimation()
                return@OnDrawListener
            }
            drawing = true
            Log.d("PaywallFrame", "Image cache ready; full-width layout settled ${view.width}x${view.height}")
            if (Build.VERSION.SDK_INT >= 29 && view.isHardwareAccelerated) {
                view.viewTreeObserver.registerFrameCommitCallback { complete(true) }
                view.postInvalidateOnAnimation()
            } else {
                view.post { complete(true) }
            }
        }
    }
    private val poll = object : Runnable {
        override fun run() {
            if (finished) return
            if (SystemClock.uptimeMillis() >= deadline || !root.isAttachedToWindow) {
                // Deadline with a full-size paywall in place: show it rather than close the screen on the user.
                val view = target
                complete(
                    root.isAttachedToWindow && view != null && view.isShown && view.height > 0 &&
                        kotlin.math.abs(view.width - root.width) <= 2,
                )
                return
            }
            if (target == null) {
                target = findPaywall(root)
                target?.let { view ->
                    Log.d("PaywallFrame", "Found native paywall view")
                    foundAt = SystemClock.uptimeMillis()
                    observer = view.viewTreeObserver
                    observer?.addOnDrawListener(drawListener)
                    view.invalidate()
                }
            }
            handler.postDelayed(this, 16)
        }
    }

    fun start() { handler.post(poll) }

    private companion object {
        const val PENDING_GRACE_MS = 800L
    }

    private fun complete(ready: Boolean) {
        if (finished) return
        finished = true
        Log.d("PaywallFrame", "Frame wait complete ready=$ready found=${target != null} drawing=$drawing")
        handler.removeCallbacks(poll)
        // Listener removal is prohibited inside onDraw itself.
        handler.post {
            observer?.takeIf { it.isAlive }?.removeOnDrawListener(drawListener)
            result.success(ready)
        }
    }


    private fun findPaywall(view: View): ViewGroup? {
        if (view is ViewGroup) {
            // Ignore a warm-up view that is still being detached outside the viewport.
            if (view.javaClass.name == "com.revenuecat.purchases.ui.revenuecatui.views.PaywallView" &&
                isStagedOrShown(view)) return view
            for (i in 0 until view.childCount) findPaywall(view.getChildAt(i))?.let { return it }
        }
        return null
    }

    /**
     * The route stages the view just left of the screen (about one pixel of it overlapping) and then slides it in.
     * On some devices that sliver rounds to nothing, so getGlobalVisibleRect is empty even for the right view.
     * Accept a view whose right edge is at (or within a few pixels of) the screen's left edge or further right;
     * the old warm-up view sits a full width plus 100 dp away and is still ignored.
     */
    private fun isStagedOrShown(view: View): Boolean {
        if (view.getGlobalVisibleRect(Rect())) return true
        if (!view.isShown || view.width <= 0) return false
        val loc = IntArray(2)
        view.getLocationOnScreen(loc)
        val right = loc[0] + view.width
        return right >= -4 && loc[0] <= root.width
    }

    private fun layoutPending(view: View): Boolean {
        if (view.isLayoutRequested) return true
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) if (layoutPending(view.getChildAt(i))) return true
        }
        return false
    }
}
