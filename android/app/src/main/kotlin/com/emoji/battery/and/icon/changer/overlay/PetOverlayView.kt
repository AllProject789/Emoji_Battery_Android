package com.emoji.battery.and.icon.changer.overlay

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.drawable.Animatable
import android.graphics.drawable.Drawable
import android.os.SystemClock
import android.view.View
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin
import kotlin.random.Random

/**
 * Pet On Screen: a strip window along the bottom of the screen (touch-through) where up to 6 pets
 * walk left/right, turn at the edges and every few seconds stop for an action.
 *
 * Two kinds of pet:
 * - **Sprite pets** ([PetRender.frames] set, e.g. WC 2026): one still per pose, all facing RIGHT
 *   (`<frames><n>.webp`). Walking steps through run frames 1→2→3→10 by DISTANCE walked (so feet
 *   don't slide), then sits (11, with zzz), strikes a pose (38–46) or jumps (18 crouch, 19 air).
 *   No bob/rotation — like the reference app.
 * - **Legacy pets** (single PNG / animated WebP): the old procedural hop, flip, spin, nap.
 */
@SuppressLint("ViewConstructor")
class PetOverlayView(context: Context) : View(context) {

    private enum class Act { JUMP, SPIN, SLEEP, WIGGLE, BOUNCE, SIT, POSE }

    private class Walker(val pet: PetRender) {
        val sprite = pet.frames != null
        var x = -1f // px, centre; -1 = not placed yet
        var dir = if (Random.nextBoolean()) 1f else -1f
        var speedDp = if (sprite) Random.nextFloat() * 10f + 30f else Random.nextFloat() * 15f + 42f // dp / s
        var walkedDp = 0f // drives the run-frame index for sprite pets
        var act: Act? = null // current action, null = walking
        var actT = 0f // s since the action started
        var actLen = 0f // s the action lasts
        var poseFrame = POSES.first()
        var runLeft = Random.nextFloat() * 3f + 3f // s until the next action
        var phase = Random.nextFloat() * 2f * PI.toFloat()
    }

    var sizeDp = 72f
        set(value) { field = value; invalidate() }

    var pets: List<PetRender> = emptyList()
        set(value) {
            if (value == field) return
            field = value
            walkers = value.map { Walker(it) }
            syncDrawables()
            syncFrames()
            invalidate()
        }

    private var walkers: List<Walker> = emptyList()
    private val density = resources.displayMetrics.density
    private val emojiPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val bitmapPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
    private val drawables = HashMap<String, Drawable?>()
    private val frames = HashMap<String, Bitmap?>() // "<base><n>" → decoded still
    private val dst = RectF()
    private var lastFrame = 0L
    private var running = false

    private fun syncDrawables() {
        val wanted = pets.filter { it.frames == null }.mapNotNull { it.item.asset }.toSet()
        drawables.keys.filter { it !in wanted }.forEach { k ->
            drawables.remove(k)?.let { (it as? Animatable)?.stop(); it.callback = null }
        }
        for (asset in wanted) {
            if (!drawables.containsKey(asset)) {
                drawables[asset] = AssetDrawables.load(context, asset)?.also { d ->
                    d.callback = this
                    if (running) (d as? Animatable)?.start()
                }
            }
        }
    }

    private fun syncFrames() {
        val wanted = pets.mapNotNull { it.frames }.flatMap { base -> ALL_FRAMES.map { "$base$it" } }.toSet()
        frames.keys.filter { it !in wanted }.forEach { frames.remove(it)?.recycle() }
        for (key in wanted) {
            if (frames.containsKey(key)) continue
            frames[key] = runCatching {
                context.assets.open("flutter_assets/$key.webp").use { BitmapFactory.decodeStream(it) }
            }.getOrNull()
        }
    }

    private fun frame(w: Walker, n: Int): Bitmap? = frames["${w.pet.frames}$n"]

    override fun verifyDrawable(who: Drawable): Boolean = drawables.containsValue(who) || super.verifyDrawable(who)

    // ── Frame loop (only while attached + visible) ──────────────────────────
    private val tick = object : Runnable {
        override fun run() {
            if (!running) return
            invalidate()
            postOnAnimation(this)
        }
    }

    private fun setRunning(on: Boolean) {
        if (on == running) return
        running = on
        drawables.values.forEach { d ->
            val a = d as? Animatable ?: return@forEach
            if (on) a.start() else a.stop()
        }
        if (on) {
            lastFrame = SystemClock.uptimeMillis()
            postOnAnimation(tick)
        } else {
            removeCallbacks(tick)
        }
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        setRunning(visibility == VISIBLE)
    }

    override fun onDetachedFromWindow() {
        setRunning(false)
        super.onDetachedFromWindow()
    }

    override fun onVisibilityChanged(changedView: View, visibility: Int) {
        super.onVisibilityChanged(changedView, visibility)
        if (isAttachedToWindow) setRunning(visibility == VISIBLE && this.visibility == VISIBLE)
    }

    // ── Movement ────────────────────────────────────────────────────────────
    private fun startAction(w: Walker) {
        val a = if (w.sprite) {
            val r = Random.nextFloat()
            when {
                r < 0.45f -> Act.POSE
                r < 0.72f -> Act.SIT
                else -> Act.JUMP
            }
        } else {
            listOf(Act.JUMP, Act.SPIN, Act.SLEEP, Act.WIGGLE, Act.BOUNCE).random()
        }
        w.act = a
        w.actT = 0f
        w.actLen = when (a) {
            Act.SIT -> Random.nextFloat() * 1.5f + 3.5f
            Act.POSE -> Random.nextFloat() * 1f + 1.6f
            Act.SLEEP -> 3f
            Act.SPIN -> 1.1f
            Act.JUMP -> if (w.sprite) 0.9f else 1.2f
            else -> 1.6f
        }
        if (a == Act.POSE) w.poseFrame = POSES.random()
    }

    private fun step(w: Walker, dt: Float, size: Float) {
        val half = size / 2f
        if (w.x < 0f) w.x = Random.nextFloat() * (width - size).coerceAtLeast(1f) + half
        if (w.act != null) {
            w.actT += dt
            if (w.actT >= w.actLen) {
                w.act = null
                w.runLeft = Random.nextFloat() * 4f + 3f
                if (Random.nextFloat() < 0.3f) w.dir = -w.dir
            }
            return
        }
        w.runLeft -= dt
        if (w.runLeft <= 0f) {
            startAction(w)
            return
        }
        w.x += w.dir * w.speedDp * density * dt
        w.walkedDp += w.speedDp * dt
        w.phase += dt * 14f
        if (w.x < half) { w.x = half; w.dir = 1f }
        if (w.x > width - half) { w.x = width - half; w.dir = -1f }
    }

    // ── Drawing ─────────────────────────────────────────────────────────────
    override fun onDraw(canvas: Canvas) {
        val now = SystemClock.uptimeMillis()
        val dt = ((now - lastFrame) / 1000f).coerceIn(0f, 0.1f)
        lastFrame = now
        val size = sizeDp * density
        val ground = height.toFloat()
        for (w in walkers) {
            step(w, dt, size)
            if (w.sprite) drawSprite(canvas, w, size, ground) else drawLegacy(canvas, w, size, ground)
        }
    }

    private fun drawSprite(canvas: Canvas, w: Walker, size: Float, ground: Float) {
        val t = if (w.act != null) (w.actT / w.actLen).coerceIn(0f, 1f) else 0f
        var hop = 0f
        val n = when (w.act) {
            null -> RUN[((w.walkedDp / (sizeDp * STRIDE)).toInt()) % RUN.size]
            Act.SIT -> 11
            Act.POSE -> w.poseFrame
            Act.JUMP -> when {
                t < 0.17f || t > 0.83f -> 18 // crouch before take-off / on landing
                else -> {
                    hop = sin((t - 0.17f) / 0.66f * PI.toFloat()) * size * 0.55f
                    19
                }
            }
            else -> RUN[0]
        }
        val bmp = frame(w, n) ?: frame(w, RUN[0]) ?: return
        val dh = size
        val dw = size * bmp.width / bmp.height
        canvas.save()
        canvas.translate(w.x, ground - hop)
        canvas.scale(w.dir, 1f) // art faces right; mirror when walking left
        dst.set(-dw / 2f, -dh, dw / 2f, 0f)
        canvas.drawBitmap(bmp, null, dst, bitmapPaint)
        canvas.restore()
        // Sitting head is lower than a standing pet's — start the zzz just above it.
        if (w.act == Act.SIT) drawZzz(canvas, w.x, ground - size * 0.55f, size, w.actT)
    }

    private fun drawLegacy(canvas: Canvas, w: Walker, size: Float, ground: Float) {
        val d = w.pet.item.asset?.let { drawables[it] }
        val walking = w.act == null
        val t = if (w.act != null) (w.actT / w.actLen).coerceIn(0f, 1f) else 0f
        var hop = 0f
        var sx = 1f
        var sy = 1f
        var rot = 0f
        if (walking) {
            val k = abs(sin(w.phase))
            hop = k * size * (if (w.pet.animated) 0.04f else 0.14f)
            if (!w.pet.animated) sy = 1f - (1f - k) * 0.07f
            rot = sin(w.phase) * 4f * w.dir
        } else when (w.act) {
            Act.JUMP -> {
                hop = sin(t * PI.toFloat()) * size * 0.9f
                rot = t * 360f * w.dir
            }
            Act.SPIN -> sx = cos(t * 4f * PI.toFloat())
            Act.BOUNCE -> {
                val k = abs(sin(t * 3f * PI.toFloat()))
                hop = k * size * 0.45f
                sy = 1f - 0.12f * (1f - k)
            }
            Act.WIGGLE -> rot = sin(t * 6f * PI.toFloat()) * 14f
            Act.SLEEP -> {
                val e = (t * 6f).coerceAtMost(1f)
                rot = 12f * e * w.dir
                sy = 1f - 0.12f * e + sin(t * 8f * PI.toFloat()) * 0.02f
            }
            else -> {}
        }
        canvas.save()
        canvas.translate(w.x, ground - hop)
        canvas.rotate(rot, 0f, -size * 0.4f)
        canvas.scale(w.dir * sx, sy)
        if (d != null) {
            val aspect = AssetDrawables.intrinsicAspect(d)
            val dw = if (aspect >= 1f) size else size * aspect
            val dh = if (aspect >= 1f) size / aspect else size
            AssetDrawables.drawInto(canvas, d, -dw / 2, -dh, dw, dh)
        } else {
            w.pet.item.emoji?.let {
                emojiPaint.textSize = size * 0.8f
                val tw = emojiPaint.measureText(it)
                canvas.drawText(it, -tw / 2, -size * 0.15f, emojiPaint)
            }
        }
        canvas.restore()
        if (w.act == Act.SLEEP) drawZzz(canvas, w.x, ground - size, size, w.actT)
    }

    private val zPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFFB06AFF.toInt(); isFakeBoldText = true }

    private fun drawZzz(canvas: Canvas, x: Float, y: Float, size: Float, t: Float) {
        for (i in 0..2) {
            val p = ((t * 0.7f + i / 3f) % 1f)
            zPaint.alpha = (255 * (1f - p)).toInt()
            zPaint.textSize = size * (0.18f + 0.12f * p)
            canvas.drawText("z", x + size * 0.15f + p * size * 0.2f, y + size * 0.2f - p * size * 0.45f, zPaint)
        }
    }

    private companion object {
        val RUN = intArrayOf(1, 2, 3, 10)
        val POSES = intArrayOf(38, 39, 40, 41, 42)
        val ALL_FRAMES = RUN.toList() + listOf(11, 18, 19) + POSES.toList()

        /** One run frame per this fraction of the pet's size walked (≈ the reference's ~160 ms/frame). */
        const val STRIDE = 0.09f
    }
}
