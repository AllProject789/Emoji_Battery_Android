package com.emoji.battery.and.icon.changer.overlay

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.Animatable
import android.graphics.drawable.Drawable
import android.view.View
import android.view.animation.AccelerateDecelerateInterpolator
import android.view.animation.OvershootInterpolator
import kotlin.math.sin

/**
 * Dynamic Island: black pill at the top centre (over the camera) with mini art on both sides and a
 * pendant swinging under it. Charging Island: the pill stretches to "⚡ Charging xx%" for a few seconds
 * when the charger is plugged in. Geometry mirrors Flutter's IslandGeometry (island_layer.dart).
 */
@SuppressLint("ViewConstructor")
class IslandOverlayView(context: Context) : View(context) {

    companion object {
        const val WIDTH_DP = 130f
        const val HEIGHT_DP = 34f
        const val TOP_DP = 6f
        const val CHARGING_WIDTH_DP = 210f
        const val PENDANT_DP = 56f
        const val PENDANT_GAP_DP = 2f
        private const val CHARGING_SHOW_MS = 4000L

        /** Window height (px) that fits pill + pendant for this render. */
        fun windowHeightPx(r: OverlayRender, density: Float): Int =
            ((TOP_DP + r.islandOffsetY.coerceAtLeast(0f) + (HEIGHT_DP + PENDANT_GAP_DP + PENDANT_DP) * r.islandScale + 12f) *
                density).toInt()
    }

    var render: OverlayRender = OverlayRender(null)
        set(value) {
            field = value
            syncDrawables()
            updateSwing()
            invalidate()
        }

    /** Dynamic Island screen's charging preview: hold the expanded charging pill. */
    var forceCharging = false
        set(value) {
            if (field == value) return
            field = value
            removeCallbacks(hideCharging)
            animateCharging(value)
        }

    var batteryLevel = 0.5f
        set(value) { field = value; if (chargingT > 0f) invalidate() }

    private val density = resources.displayMetrics.density
    private fun dp(v: Float) = v * density

    private val pill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK }
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
    }
    private val emojiPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val drawables = HashMap<String, Drawable?>()

    private var swing = 0f
    private var swingAnimator: ValueAnimator? = null

    /** 0 = resident pill, 1 = fully expanded charging pill. */
    private var chargingT = 0f
    private var chargingAnimator: ValueAnimator? = null
    private val hideCharging = Runnable { animateCharging(false) }

    // ── Assets ──────────────────────────────────────────────────────────────
    private fun assets(): Set<String> {
        val i = render.island ?: return emptySet()
        return listOfNotNull(i.pendant?.asset, i.left?.asset, i.right?.asset).toSet()
    }

    private fun syncDrawables() {
        val wanted = assets()
        drawables.keys.filter { it !in wanted }.forEach { k ->
            drawables.remove(k)?.let { (it as? Animatable)?.stop(); it.callback = null }
        }
        for (a in wanted) {
            if (!drawables.containsKey(a)) {
                drawables[a] = AssetDrawables.load(context, a)?.also { d ->
                    d.callback = this
                    if (isAttachedToWindow && visibility == VISIBLE) (d as? Animatable)?.start()
                }
            }
        }
    }

    override fun verifyDrawable(who: Drawable): Boolean = drawables.containsValue(who) || super.verifyDrawable(who)

    private fun setAnimating(on: Boolean) {
        drawables.values.forEach { d -> (d as? Animatable)?.let { if (on) it.start() else it.stop() } }
        if (on) updateSwing() else { swingAnimator?.cancel(); swingAnimator = null }
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        setAnimating(visibility == VISIBLE)
    }

    override fun onDetachedFromWindow() {
        setAnimating(false)
        removeCallbacks(hideCharging)
        chargingAnimator?.cancel()
        super.onDetachedFromWindow()
    }

    override fun onVisibilityChanged(changedView: View, visibility: Int) {
        super.onVisibilityChanged(changedView, visibility)
        if (isAttachedToWindow) setAnimating(visibility == VISIBLE && this.visibility == VISIBLE)
    }

    /** Pendant swings like it hangs on a string (only while there is a pendant). */
    private fun updateSwing() {
        val want = render.island?.pendant != null && render.islandResident && isAttachedToWindow
        if (want && swingAnimator == null) {
            swingAnimator = ValueAnimator.ofFloat(0f, (2 * Math.PI).toFloat()).apply {
                duration = 1600
                repeatCount = ValueAnimator.INFINITE
                interpolator = null
                addUpdateListener { swing = sin(it.animatedValue as Float); invalidate() }
                start()
            }
        } else if (!want) {
            swingAnimator?.cancel()
            swingAnimator = null
        }
    }

    // ── Charging island ─────────────────────────────────────────────────────
    fun onPowerConnected() {
        if (render.island == null || !render.islandCharging) return
        removeCallbacks(hideCharging)
        animateCharging(true)
        postDelayed(hideCharging, CHARGING_SHOW_MS)
    }

    private fun animateCharging(show: Boolean) {
        chargingAnimator?.cancel()
        chargingAnimator = ValueAnimator.ofFloat(chargingT, if (show) 1f else 0f).apply {
            duration = if (show) 420 else 300
            interpolator = if (show) OvershootInterpolator(1.4f) else AccelerateDecelerateInterpolator()
            addUpdateListener { chargingT = it.animatedValue as Float; invalidate() }
            start()
        }
    }

    // ── Drawing ─────────────────────────────────────────────────────────────
    private fun drawArt(canvas: Canvas, item: RenderItem, left: Float, top: Float, size: Float) {
        val d = item.asset?.let { drawables[it] }
        if (d != null) {
            val aspect = AssetDrawables.intrinsicAspect(d)
            val w = if (aspect >= 1f) size else size * aspect
            val h = if (aspect >= 1f) size / aspect else size
            AssetDrawables.drawInto(canvas, d, left + (size - w) / 2, top + (size - h) / 2, w, h)
        } else item.emoji?.let {
            emojiPaint.textSize = size * 0.8f
            val tw = emojiPaint.measureText(it)
            canvas.drawText(it, left + (size - tw) / 2, top + size * 0.78f, emojiPaint)
        }
    }

    override fun onDraw(canvas: Canvas) {
        val r = render
        val island = r.island ?: return
        val s = r.islandScale
        val h = dp(HEIGHT_DP * s)
        val cx = width / 2f + dp(r.islandOffsetX)
        val top = dp(TOP_DP + r.islandOffsetY)
        val t = chargingT.coerceAtLeast(0f)
        val showPill = r.islandResident || t > 0.01f
        if (!showPill) return

        val baseW = if (r.islandResident) dp(WIDTH_DP * s) else h
        val w = baseW + (dp(CHARGING_WIDTH_DP * s) - baseW) * t
        val rect = RectF(cx - w / 2, top, cx + w / 2, top + h)
        canvas.drawRoundRect(rect, h / 2, h / 2, pill)

        val pad = h * 0.28f
        val art = h * 0.7f
        if (t < 0.5f) {
            val a = ((1f - t * 2f) * 255).toInt().coerceIn(0, 255)
            canvas.saveLayerAlpha(rect, a)
            island.left?.let { drawArt(canvas, it, rect.left + pad, top + (h - art) / 2, art) }
            island.right?.let { drawArt(canvas, it, rect.right - pad - art, top + (h - art) / 2, art) }
            canvas.restore()
        } else {
            drawCharging(canvas, rect, h, ((t - 0.5f) * 2f * 255).toInt().coerceIn(0, 255))
        }

        // Pendant hanging under the pill, swinging around its top centre.
        val pendant = island.pendant
        if (pendant != null && r.islandResident) {
            val ps = dp(PENDANT_DP * s)
            val pTop = top + h + dp(PENDANT_GAP_DP)
            canvas.save()
            canvas.rotate(swing * 6f, cx, pTop)
            drawArt(canvas, pendant, cx - ps / 2, pTop, ps)
            canvas.restore()
        }
    }

    private fun drawCharging(canvas: Canvas, rect: RectF, h: Float, alpha: Int) {
        val pad = h * 0.32f
        val cy = rect.centerY()
        text.alpha = alpha
        paint.alpha = alpha
        // ⚡ bolt
        paint.color = Color.WHITE
        paint.alpha = alpha
        paint.style = Paint.Style.FILL
        val b = h * 0.5f
        val bx = rect.left + pad
        val bolt = Path().apply {
            moveTo(bx + b * 0.55f, cy - b * 0.55f)
            lineTo(bx + b * 0.1f, cy + b * 0.08f)
            lineTo(bx + b * 0.42f, cy + b * 0.08f)
            lineTo(bx + b * 0.3f, cy + b * 0.55f)
            lineTo(bx + b * 0.78f, cy - b * 0.08f)
            lineTo(bx + b * 0.46f, cy - b * 0.08f)
            close()
        }
        canvas.drawPath(bolt, paint)
        text.textSize = h * 0.4f
        val labelX = bx + b + h * 0.12f
        // Fit translated labels before the mini battery; physical geometry stays the same.
        val labelWidth = (rect.right - pad - h * 1.15f - labelX).coerceAtLeast(1f)
        val measured = text.measureText(render.chargingLabel)
        if (measured > labelWidth) text.textSize *= labelWidth / measured
        canvas.drawText(render.chargingLabel, labelX, cy + text.textSize * 0.36f, text)

        // mini battery + %
        val bh = h * 0.42f
        val bw = bh * 2f
        val right = rect.right - pad
        val body = RectF(right - bw, cy - bh / 2, right, cy + bh / 2)
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = h * 0.05f
        paint.color = Color.WHITE
        paint.alpha = (alpha * 0.8f).toInt()
        canvas.drawRoundRect(body, bh * 0.3f, bh * 0.3f, paint)
        paint.style = Paint.Style.FILL
        paint.color = 0xFF34C759.toInt()
        paint.alpha = alpha
        val inset = h * 0.07f
        val fillW = (body.width() - inset * 2) * batteryLevel.coerceIn(0.05f, 1f)
        canvas.drawRoundRect(
            RectF(body.left + inset, body.top + inset, body.left + inset + fillW, body.bottom - inset),
            bh * 0.2f, bh * 0.2f, paint,
        )
        val pct = "${(batteryLevel * 100).toInt()}%"
        val pw = text.measureText(pct)
        canvas.drawText(pct, body.left - h * 0.15f - pw, cy + text.textSize * 0.36f, text)
        text.alpha = 255
    }
}
