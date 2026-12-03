package com.emoji.battery.and.icon.changer.ads

import android.animation.Keyframe
import android.animation.ObjectAnimator
import android.animation.PropertyValuesHolder
import android.animation.ValueAnimator
import android.content.Context
import android.view.LayoutInflater
import android.view.View
import android.view.Gravity
import android.util.TypedValue
import android.view.animation.AccelerateDecelerateInterpolator
import android.view.animation.LinearInterpolator
import android.widget.ImageView
import android.widget.TextView
import android.widget.LinearLayout
import java.lang.ref.WeakReference
import com.emoji.battery.and.icon.changer.R
import com.google.android.gms.ads.nativead.MediaView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.plugins.googlemobileads.NativeAdFactory

/**
 * Inflates one of the reference-style native layouts and binds the ad onto it. Registered in MainActivity under the
 * factory ids NativeStyle uses on the Dart side ("adSmall", "adMedia", "adBottom", "adLarge", "adFull", "adCompact"). Every view except the headline and
 * CTA is optional, so one class serves all three layouts.
 */
class LayoutNativeAdFactory(private val context: Context, private val layoutId: Int) : NativeAdFactory {
    override fun createNativeAd(nativeAd: NativeAd, customOptions: MutableMap<String, Any>?): NativeAdView {
        val adView = LayoutInflater.from(context).inflate(layoutId, null) as NativeAdView

        adView.findViewById<TextView>(R.id.ad_headline).let {
            it.text = nativeAd.headline
            adView.headlineView = it
        }
        adView.findViewById<TextView?>(R.id.ad_body)?.let {
            it.text = nativeAd.body ?: nativeAd.advertiser ?: ""
            it.visibility = if (it.text.isNullOrEmpty()) View.GONE else View.VISIBLE
            adView.bodyView = it
        }
        adView.findViewById<ImageView?>(R.id.ad_app_icon)?.let {
            val icon = nativeAd.icon
            if (icon == null) {
                it.visibility = View.GONE
            } else {
                it.setImageDrawable(icon.drawable)
                it.visibility = View.VISIBLE
            }
            adView.iconView = it
        }
        val frame = adView.findViewById<View>(R.id.ad_cta_frame)
        adView.findViewById<TextView>(R.id.ad_call_to_action).let {
            val cta = nativeAd.callToAction
            it.text = cta?.uppercase() ?: ""
            frame.visibility = if (cta.isNullOrEmpty()) View.INVISIBLE else View.VISIBLE
            adView.callToActionView = it
        }
        startShine(frame, adView.findViewById(R.id.ad_cta_shine))
        adView.findViewById<MediaView?>(R.id.ad_media)?.let {
            nativeAd.mediaContent?.let { content -> it.mediaContent = content }
            it.setImageScaleType(ImageView.ScaleType.FIT_CENTER)
            adView.mediaView = it
        }
        adView.setNativeAd(nativeAd)
        if (layoutId == R.layout.native_ad_collapsible) {
            setCollapsed(adView, false)
            (customOptions?.get("collapsibleId") as? String)?.let { id ->
                collapsibleViews.entries.removeAll { it.value.get() == null }
                collapsibleViews[id] = WeakReference(adView)
            }
        }
        return adView
    }

    /**
     * Reference highlight: a soft white streak sweeps left → right across the (brand-gradient) button, then rests.
     * The pill clips it (clipToOutline on the rounded background); it never takes touches, so the button stays tappable.
     */
    private fun startShine(frame: View, shine: View) {
        frame.clipToOutline = true
        shine.translationX = -shine.layoutParams.width.toFloat() * 2
        var animator: ObjectAnimator? = null
        fun startSweep() {
            if (animator != null || frame.width == 0) return
            val w = shine.layoutParams.width.toFloat()
            // Keyframes: rest off the left edge for the first ~40 %, then sweep across.
            val rest = SHINE_REST_MS.toFloat() / (SHINE_REST_MS + SHINE_SWEEP_MS)
            val holder = PropertyValuesHolder.ofKeyframe(
                View.TRANSLATION_X,
                Keyframe.ofFloat(0f, -w),
                Keyframe.ofFloat(rest, -w),
                Keyframe.ofFloat(1f, frame.width.toFloat()).apply { interpolator = AccelerateDecelerateInterpolator() },
            )
            animator = ObjectAnimator.ofPropertyValuesHolder(shine, holder).apply {
                duration = SHINE_SWEEP_MS + SHINE_REST_MS
                interpolator = LinearInterpolator()
                repeatCount = ValueAnimator.INFINITE
                repeatMode = ValueAnimator.RESTART
            }
            animator?.start() // the animator's own start (a bare start() here once recursed into this helper)
        }
        frame.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> startSweep() }
        frame.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) = startSweep()
            override fun onViewDetachedFromWindow(v: View) {
                animator?.cancel()
                animator = null
            }
        })
    }

    companion object {
        private val collapsibleViews = mutableMapOf<String, WeakReference<NativeAdView>>()

        fun collapse(id: String): Boolean {
            val view = collapsibleViews[id]?.get() ?: return false
            view.mediaView?.mediaContent?.videoController?.pause()
            setCollapsed(view, true)
            return true
        }

        /** Reflow the SAME registered assets/ad; collapsing never requests a second impression or ad. */
        private fun setCollapsed(view: NativeAdView, collapsed: Boolean) {
            fun dp(value: Int) = (value * view.resources.displayMetrics.density + 0.5f).toInt()
            view.findViewById<View>(R.id.ad_collapsible_media).visibility = if (collapsed) View.GONE else View.VISIBLE
            val details = view.findViewById<LinearLayout>(R.id.ad_collapsible_details)
            details.orientation = if (collapsed) LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
            details.gravity = Gravity.CENTER_VERTICAL
            details.setPadding(dp(if (collapsed) 14 else 8), dp(if (collapsed) 14 else 8),
                dp(if (collapsed) 14 else 8), dp(if (collapsed) 14 else 8))
            details.layoutParams.height = dp(if (collapsed) 88 else 136)
            view.findViewById<View>(R.id.ad_collapsible_header).layoutParams = LinearLayout.LayoutParams(
                if (collapsed) 0 else LinearLayout.LayoutParams.MATCH_PARENT, dp(if (collapsed) 60 else 64),
                if (collapsed) 1f else 0f,
            )
            view.findViewById<View>(R.id.ad_app_icon).layoutParams = LinearLayout.LayoutParams(
                dp(if (collapsed) 60 else 44), dp(if (collapsed) 60 else 44),
            ).apply { marginEnd = dp(12) }
            view.findViewById<View>(R.id.ad_cta_frame).layoutParams = LinearLayout.LayoutParams(
                if (collapsed) dp(98) else LinearLayout.LayoutParams.MATCH_PARENT, dp(48),
            ).apply { if (collapsed) marginStart = dp(12) else topMargin = dp(8) }
            view.findViewById<TextView>(R.id.ad_headline).setTextSize(TypedValue.COMPLEX_UNIT_SP, if (collapsed) 12f else 14f)
            view.findViewById<TextView>(R.id.ad_body).setTextSize(TypedValue.COMPLEX_UNIT_SP, if (collapsed) 12f else 14f)
            view.findViewById<TextView>(R.id.ad_call_to_action).setTextSize(TypedValue.COMPLEX_UNIT_SP, if (collapsed) 14f else 16f)
            view.requestLayout()
        }

        private const val SHINE_SWEEP_MS = 1200L
        private const val SHINE_REST_MS = 900L

        const val SMALL = "adSmall"
        const val COLLAPSIBLE = "adCollapsible"
        const val MEDIA = "adMedia"
        const val BOTTOM = "adBottom"
        const val LARGE = "adLarge"
        const val FULL = "adFull"
        const val COMPACT = "adCompact"
    }
}
