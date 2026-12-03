package com.emoji.battery.and.icon.changer.overlay

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.drawable.Animatable
import android.graphics.drawable.Drawable
import android.view.View

/**
 * Full-screen, touch-through layer that draws the user's stickers (max 5) at their saved screen
 * position. Same coordinates as Flutter's Sticker screen: x = fraction of width, y = dp from top.
 * GIF / animated WebP stickers play in a loop (see [AssetDrawables]).
 */
@SuppressLint("ViewConstructor")
class StickerOverlayView(context: Context) : View(context) {

    var stickers: List<StickerRender> = emptyList()
        set(value) {
            field = value
            syncDrawables()
            invalidate()
        }

    private val density = resources.displayMetrics.density
    private val emojiPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val drawables = HashMap<String, Drawable?>()

    /** Load new assets, drop unused ones, keep animations running only while attached. */
    private fun syncDrawables() {
        val wanted = stickers.mapNotNull { it.item.asset }.toSet()
        drawables.keys.filter { it !in wanted }.forEach { key ->
            drawables.remove(key)?.let { stop(it) }
        }
        for (asset in wanted) {
            if (!drawables.containsKey(asset)) {
                drawables[asset] = AssetDrawables.load(context, asset)?.also { d ->
                    d.callback = this
                    if (isAttachedToWindow) start(d)
                }
            }
        }
    }

    private fun start(d: Drawable) = (d as? Animatable)?.start()
    private fun stop(d: Drawable) {
        (d as? Animatable)?.stop()
        d.callback = null
    }

    override fun verifyDrawable(who: Drawable): Boolean = drawables.containsValue(who) || super.verifyDrawable(who)

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        drawables.values.forEach { it?.let(::start) }
    }

    override fun onDetachedFromWindow() {
        drawables.values.forEach { (it as? Animatable)?.stop() }
        super.onDetachedFromWindow()
    }

    override fun onVisibilityChanged(changedView: View, visibility: Int) {
        super.onVisibilityChanged(changedView, visibility)
        // Hidden in Not-Allowed apps → don't burn frames.
        drawables.values.forEach { d ->
            val a = d as? Animatable ?: return@forEach
            if (visibility == VISIBLE && isAttachedToWindow) a.start() else a.stop()
        }
    }

    override fun onDraw(canvas: Canvas) {
        for (st in stickers) {
            val s = st.size * density
            val cx = width * st.x
            val cy = st.y * density
            canvas.save()
            canvas.rotate(st.rotation, cx, cy)
            val d = st.item.asset?.let { drawables[it] }
            if (d != null) {
                val aspect = AssetDrawables.intrinsicAspect(d)
                val dw = if (aspect >= 1f) s else s * aspect
                val dh = if (aspect >= 1f) s / aspect else s
                AssetDrawables.drawInto(canvas, d, cx - dw / 2, cy - dh / 2, dw, dh)
            } else {
                st.item.emoji?.let {
                    emojiPaint.textSize = s * 0.8f
                    val w = emojiPaint.measureText(it)
                    canvas.drawText(it, cx - w / 2, cy + emojiPaint.textSize * 0.36f, emojiPaint)
                }
            }
            canvas.restore()
        }
    }
}
