package com.emoji.battery.and.icon.changer.overlay

import android.content.Context
import android.graphics.Canvas
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.drawable.AnimatedImageDrawable
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import kotlin.math.max

/**
 * Loads Flutter assets (`flutter_assets/<path>`) as Drawables for the overlay views.
 * Android 9+: GIF / animated WebP become a looping [AnimatedImageDrawable] (caller sets the
 * callback and starts it). Older Android, or PNG: a static [BitmapDrawable] (first frame).
 */
object AssetDrawables {

    /** Decode at most this many px on the long side (stickers/pets are drawn ≤ ~200dp). */
    private const val MAX_PX = 480

    fun load(ctx: Context, asset: String?): Drawable? {
        if (asset == null) return null
        val path = "flutter_assets/$asset"
        if (Build.VERSION.SDK_INT >= 28) {
            runCatching {
                val src = ImageDecoder.createSource(ctx.assets, path)
                val d = ImageDecoder.decodeDrawable(src) { decoder, info, _ ->
                    val long = max(info.size.width, info.size.height)
                    if (long > MAX_PX) decoder.setTargetSampleSize(long / MAX_PX)
                }
                if (d is AnimatedImageDrawable) d.repeatCount = AnimatedImageDrawable.REPEAT_INFINITE
                return d
            }
        }
        return runCatching {
            ctx.assets.open(path).use { BitmapFactory.decodeStream(it) }
        }.getOrNull()?.let { BitmapDrawable(ctx.resources, it) }
    }

    /**
     * Draws [d] into the rect (left, top, w, h). Uses a canvas transform instead of setBounds:
     * AnimatedImageDrawable ignored bounds on the overlay window (drew at intrinsic size at 0,0).
     */
    fun drawInto(canvas: Canvas, d: Drawable, left: Float, top: Float, w: Float, h: Float) {
        val iw = d.intrinsicWidth.takeIf { it > 0 } ?: w.toInt().coerceAtLeast(1)
        val ih = d.intrinsicHeight.takeIf { it > 0 } ?: h.toInt().coerceAtLeast(1)
        d.setBounds(0, 0, iw, ih)
        canvas.save()
        canvas.translate(left, top)
        canvas.scale(w / iw, h / ih)
        d.draw(canvas)
        canvas.restore()
    }

    fun intrinsicAspect(d: Drawable): Float {
        val w = d.intrinsicWidth
        val h = d.intrinsicHeight
        return if (w > 0 && h > 0) w.toFloat() / h else 1f
    }
}
