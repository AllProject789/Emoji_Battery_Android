package com.emoji.battery.and.icon.changer.overlay

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.view.MotionEvent
import android.view.ViewConfiguration
import android.view.View
import android.view.animation.AccelerateDecelerateInterpolator
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.max
import kotlin.math.min

/**
 * Draws the custom status bar on the overlay window (same layout as Flutter's StatusBarPreview):
 * [time][ringer][airplane][emoji][pet] ...... [wifi][signal][5G][xx%][battery][⚡]
 */
@SuppressLint("ViewConstructor")
class StatusBarOverlayView(context: Context) : View(context) {

    var gesturesEnabled = false
    var onGesture: ((String) -> Unit)? = null
    private var startX = 0f
    private var startY = 0f
    private var startTime = 0L
    private var gestureSent = false
    private var moved = false
    private val touchSlop = ViewConfiguration.get(context).scaledTouchSlop

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (!gesturesEnabled) return false
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                startX = event.rawX; startY = event.rawY; startTime = event.eventTime
                gestureSent = false; moved = false
            }
            MotionEvent.ACTION_MOVE, MotionEvent.ACTION_UP -> {
                val dx = event.rawX - startX
                val dy = event.rawY - startY
                if (kotlin.math.abs(dx) > touchSlop || kotlin.math.abs(dy) > touchSlop) moved = true
                if (!gestureSent && event.pointerCount == 1) {
                    val threshold = maxOf(touchSlop * 2f, dp(12f))
                    val gesture = when {
                        dy > threshold && dy > kotlin.math.abs(dx) * 1.2f -> "down"
                        dx > threshold && dx > kotlin.math.abs(dy) * 1.2f -> "right"
                        event.actionMasked == MotionEvent.ACTION_UP && !moved &&
                            event.eventTime - startTime < ViewConfiguration.getLongPressTimeout() -> "tap"
                        else -> null
                    }
                    if (gesture != null) {
                        gestureSent = true
                        if (gesture == "tap") performClick()
                        onGesture?.invoke(gesture)
                    }
                }
            }
            MotionEvent.ACTION_POINTER_DOWN, MotionEvent.ACTION_CANCEL -> gestureSent = true
        }
        return true
    }

    override fun performClick(): Boolean { super.performClick(); return true }

    var render: OverlayRender = OverlayRender(null)
        set(value) {
            field = value
            bitmaps.clear()
            updatePetAnimation()
            invalidate()
        }

    var batteryLevel = 0.5f
        set(value) { field = value; invalidate() }
    var charging = false
        set(value) { field = value; invalidate() }
    /** Detected mobile-data type ("4G"…) or null; used when dataType is Auto. */
    var dataLabel: String? = null
        set(value) { field = value; invalidate() }
    var wifiOn = true
        set(value) { field = value; invalidate() }
    var airplaneOn = false
        set(value) { field = value; invalidate() }
    var silentOn = false
        set(value) { field = value; invalidate() }

    private val density = resources.displayMetrics.density
    private fun dp(v: Float) = v * density

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
    }
    private val emojiPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val bitmaps = HashMap<String, Bitmap?>()
    // Follows the phone's 12/24-hour setting (re-read on every draw; the time tick redraws each minute).
    private val timeFormat24 = SimpleDateFormat("HH:mm", Locale.getDefault())
    private val timeFormat12 = SimpleDateFormat("h:mm", Locale.getDefault())
    private val timeFormat get() = if (android.text.format.DateFormat.is24HourFormat(context)) timeFormat24 else timeFormat12

    private var petOffset = 0f
    private var petAnimator: ValueAnimator? = null

    // ── Assets ──────────────────────────────────────────────────────────────
    /** Flutter assets live under flutter_assets/ inside the APK. Null if not generated yet. */
    private fun bitmap(asset: String?): Bitmap? {
        if (asset == null) return null
        return bitmaps.getOrPut(asset) {
            runCatching {
                context.assets.open("flutter_assets/$asset").use { BitmapFactory.decodeStream(it) }
            }.getOrNull()
        }
    }

    // ── Pet bounce ──────────────────────────────────────────────────────────
    private fun updatePetAnimation() {
        val wantPet = render.animationEnabled && render.animation != null && render.visible("animation")
        if (wantPet && petAnimator == null) {
            petAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
                duration = 900
                repeatMode = ValueAnimator.REVERSE
                repeatCount = ValueAnimator.INFINITE
                interpolator = AccelerateDecelerateInterpolator()
                addUpdateListener { petOffset = it.animatedValue as Float; invalidate() }
                start()
            }
        } else if (!wantPet) {
            petAnimator?.cancel()
            petAnimator = null
        }
    }

    override fun onDetachedFromWindow() {
        petAnimator?.cancel()
        petAnimator = null
        super.onDetachedFromWindow()
    }

    // ── Drawing ─────────────────────────────────────────────────────────────
    override fun onDraw(canvas: Canvas) {
        val r = render
        val w = width.toFloat()
        val h = height.toFloat()
        drawBackground(canvas, r, w, h)

        val content = min(h, dp(r.heightDp)).coerceAtLeast(dp(20f))
        val cy = h / 2f
        // Per-icon size (dp, capped to the bar) and colour from the Customize Icon screens.
        fun isz(icon: String) = min(dp(r.sizeDp(icon)), content)
        val level = if (r.trollEnabled) r.trollPercent / 100f else batteryLevel

        if (r.notchEnabled) drawNotch(canvas, r, w, h)

        // Left group
        var x = dp(r.leftMarginDp)
        val timeSize = isz("dateTime")
        if (r.visible("dateTime") || r.showDate) setTimeStyle(r.dateStyle, r.color("dateTime"))
        if (r.visible("dateTime")) {
            text.textSize = timeSize
            val t = timeFormat.format(Date())
            canvas.drawText(t, x, cy + text.textSize * 0.36f, text)
            x += text.measureText(t) + dp(4f)
        }
        if (r.showDate) {
            text.textSize = timeSize * 0.8f
            val d = dateText(r.dateFormat)
            canvas.drawText(d, x, cy + text.textSize * 0.36f, text)
            x += text.measureText(d) + dp(4f)
        }
        resetTextStyle()
        if (silentOn && r.visible("ringer")) x = drawGlyph(canvas, "🔕", x, cy, isz("ringer"))
        if (airplaneOn && r.visible("airplane")) x = drawGlyph(canvas, "✈️", x, cy, isz("airplane"))
        r.emoji?.takeIf { r.visible("emotion") }?.let { e ->
            val s = min(dp(r.emojiSizeDp), content)
            x = drawItem(canvas, e, x, cy - s / 2f, s, s) + dp(4f)
        }
        r.animation?.takeIf { r.animationEnabled && r.visible("animation") }?.let { a ->
            val s = min(dp(r.animationSizeDp), content)
            drawItem(canvas, a, x, cy - s / 2f - petOffset * dp(3f), s, s)
        }

        // Right group (drawn right → left)
        var rx = w - dp(r.rightMarginDp)
        if (charging && r.visible("charge")) {
            val s = isz("charge")
            rx -= s * 0.7f
            drawBolt(canvas, rx, cy, s, r.color("charge"))
            rx -= dp(2f)
        }
        // Battery like the reference: BODY centred on the bar's middle line, character rising above.
        // Art box 2:1 (battery PNGs), body centre at 70% of its height; only its visible middle takes
        // layout width. Same numbers as Flutter's _BarBattery / StatusBarBatteryArt.
        val k = (r.batterySizeDp / 40f).coerceIn(0.6f, 1.8f)
        val artH = min(content * 0.75f * k, content * 1.1f)
        val artW = artH * 2f
        rx -= artW * 0.62f
        drawBattery(canvas, r, rx - artW * 0.2f, cy - artH * 0.7f, artW, artH, level)
        rx -= dp(3f)
        if (r.showPercent) {
            text.color = r.percentColor
            text.textSize = content * 0.4f
            val p = "${(level * 100).toInt()}%"
            val pw = text.measureText(p)
            rx -= pw
            canvas.drawText(p, rx, cy + text.textSize * 0.36f, text)
            rx -= dp(4f)
        }
        if (r.visible("data")) {
            text.color = r.color("data")
            text.textSize = isz("data") * 0.8f
            val d = if (r.dataType == "Auto") dataLabel else r.dataType
            if (d != null) {
                rx -= text.measureText(d)
                canvas.drawText(d, rx, cy + text.textSize * 0.36f, text)
                rx -= dp(4f)
            }
        }
        if (r.visible("signal")) {
            val s = isz("signal")
            rx -= s
            drawSignal(canvas, rx, cy, s, r.color("signal"))
            rx -= dp(4f)
        }
        if (wifiOn && r.visible("wifi")) {
            val s = isz("wifi")
            rx -= s
            drawWifi(canvas, rx, cy, s, r.color("wifi"))
        }
    }

    // ── Date & Time text (mirrors Dart DateFormatStyle / DateTextStyle) ─────────
    private var dateLocale = ""
    private var dateFormats = emptyMap<String, SimpleDateFormat>()

    private fun dateText(format: String): String {
        if (dateLocale != render.localeCode || dateFormats.isEmpty()) {
            dateLocale = render.localeCode
            val locale = Locale.forLanguageTag(dateLocale)
            dateFormats = mapOf(
                "full" to SimpleDateFormat("EEE, MMM d", locale),
                "dayDate" to SimpleDateFormat("EEE, d", locale),
                "monthDate" to SimpleDateFormat("MMM d", locale),
                "weekday" to SimpleDateFormat("EEEE", locale),
            )
        }
        return (dateFormats[format] ?: dateFormats.getValue("full")).format(Date())
    }

    private fun setTimeStyle(style: String, color: Int) {
        text.color = color
        text.typeface = if (style == "light") {
            Typeface.create("sans-serif-light", Typeface.NORMAL)
        } else {
            Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        text.isFakeBoldText = style == "bold"
    }

    private fun resetTextStyle() {
        text.typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        text.isFakeBoldText = false
    }

    private fun drawBackground(canvas: Canvas, r: OverlayRender, w: Float, h: Float) {
        val bg = bitmap(r.background?.asset)
        when {
            bg != null -> {
                // centre-crop
                val scale = max(w / bg.width, h / bg.height)
                val sw = w / scale
                val sh = h / scale
                val src = android.graphics.Rect(
                    ((bg.width - sw) / 2).toInt(), ((bg.height - sh) / 2).toInt(),
                    ((bg.width + sw) / 2).toInt(), ((bg.height + sh) / 2).toInt(),
                )
                canvas.drawBitmap(bg, src, RectF(0f, 0f, w, h), paint)
            }
            r.background != null -> { // template without PNG yet → its colour
                paint.shader = LinearGradient(
                    0f, 0f, 0f, h, r.background.color, blend(r.background.color, Color.WHITE, 0.5f),
                    Shader.TileMode.CLAMP,
                )
                canvas.drawRect(0f, 0f, w, h, paint)
                paint.shader = null
            }
            r.backgroundColor != null -> {
                paint.color = r.backgroundColor
                canvas.drawRect(0f, 0f, w, h, paint)
            }
            else -> { // default sky (AppGradients.sky)
                paint.shader = LinearGradient(
                    0f, 0f, 0f, h, 0xFF8FD3FF.toInt(), 0xFFCDEBFF.toInt(), Shader.TileMode.CLAMP,
                )
                canvas.drawRect(0f, 0f, w, h, paint)
                paint.shader = null
            }
        }
    }

    /** PNG if present, else emoji glyph. Returns right edge. */
    private fun drawItem(canvas: Canvas, item: RenderItem, x: Float, y: Float, w: Float, h: Float): Float {
        val bmp = bitmap(item.asset)
        if (bmp != null) {
            val scale = min(w / bmp.width, h / bmp.height)
            val dw = bmp.width * scale
            val dh = bmp.height * scale
            canvas.drawBitmap(bmp, null, RectF(x, y + (h - dh) / 2, x + dw, y + (h - dh) / 2 + dh), paint)
            return x + dw
        }
        item.emoji?.let { return drawGlyph(canvas, it, x, y + h / 2f, h) }
        return x
    }

    private fun drawGlyph(canvas: Canvas, glyph: String, x: Float, cy: Float, size: Float): Float {
        emojiPaint.textSize = size * 0.85f
        canvas.drawText(glyph, x, cy + emojiPaint.textSize * 0.36f, emojiPaint)
        return x + emojiPaint.measureText(glyph) + dp(2f)
    }

    private fun drawBattery(canvas: Canvas, r: OverlayRender, x: Float, y: Float, w: Float, h: Float, level: Float) {
        val item = r.battery
        val bmp = bitmap(item?.asset)
        if (bmp != null) {
            canvas.drawBitmap(bmp, null, RectF(x, y, x + w, y + h), paint)
            return
        }
        // Drawn fallback = Flutter's StatusBarBatteryArt: body box (0.21w, 0.5h, 0.56w, 0.4h), emoji above.
        val color = item?.color ?: 0xFFFF3D9A.toInt()
        val bx = x + w * 0.21f
        val bwBox = w * 0.56f
        val bodyH = h * 0.4f
        val by = y + h * 0.5f
        val capW = bwBox * 0.07f
        val stroke = bodyH * 0.08f
        val body = RectF(bx + stroke / 2, by + stroke / 2, bx + bwBox - capW - stroke / 2, by + bodyH - stroke / 2)
        val rad = bodyH * 0.28f
        paint.style = Paint.Style.FILL
        paint.color = Color.WHITE
        canvas.drawRoundRect(body, rad, rad, paint)
        val inset = stroke * 1.4f
        val fillW = (body.width() - inset * 2) * level.coerceIn(0f, 1f)
        paint.color = color
        canvas.drawRoundRect(
            RectF(body.left + inset, body.top + inset, body.left + inset + fillW, body.bottom - inset),
            rad * 0.6f, rad * 0.6f, paint,
        )
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = stroke
        paint.color = blend(color, Color.BLACK, 0.25f)
        canvas.drawRoundRect(body, rad, rad, paint)
        paint.style = Paint.Style.FILL
        canvas.drawRoundRect(
            RectF(body.right + stroke / 2, by + bodyH * 0.32f, body.right + stroke / 2 + capW, by + bodyH * 0.68f),
            capW, capW, paint,
        )
        // Emoji sits ON TOP of the body (centred over it, not the cap), like the PNG characters.
        item?.emoji?.let { e ->
            emojiPaint.textSize = h * 0.46f
            val ex = bx + bwBox * 0.93f / 2f - emojiPaint.measureText(e) / 2f
            val ecy = y + h * 0.1f + h * 0.23f
            canvas.drawText(e, ex, ecy + emojiPaint.textSize * 0.36f, emojiPaint)
        }
    }

    private fun drawNotch(canvas: Canvas, r: OverlayRender, w: Float, h: Float) {
        val nh = h * 0.7f
        val nw = nh * 3.6f
        val left = (w - nw) / 2f
        paint.color = Color.BLACK
        canvas.drawRoundRect(RectF(left, (h - nh) / 2f, left + nw, (h + nh) / 2f), nh / 2, nh / 2, paint)
        r.notch?.let { n ->
            val s = nh * 0.8f
            drawItem(canvas, n, (w - s) / 2f, (h - s) / 2f, s, s)
        }
    }

    private fun drawWifi(canvas: Canvas, x: Float, cy: Float, s: Float, color: Int) {
        paint.color = color
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = s * 0.12f
        paint.strokeCap = Paint.Cap.ROUND
        val cx = x + s / 2
        val by = cy + s * 0.38f
        for (i in 1..3) {
            val rr = s * 0.17f * i + s * 0.05f
            canvas.drawArc(RectF(cx - rr, by - rr, cx + rr, by + rr), 225f, 90f, false, paint)
        }
        paint.style = Paint.Style.FILL
        canvas.drawCircle(cx, by - s * 0.02f, s * 0.08f, paint)
    }

    private fun drawSignal(canvas: Canvas, x: Float, cy: Float, s: Float, color: Int) {
        paint.color = color
        paint.style = Paint.Style.FILL
        val bw = s * 0.18f
        for (i in 0 until 4) {
            val bh = s * (0.25f + 0.22f * i)
            val bx = x + i * (bw + s * 0.07f)
            canvas.drawRoundRect(RectF(bx, cy + s * 0.4f - bh, bx + bw, cy + s * 0.4f), bw / 3, bw / 3, paint)
        }
    }

    private fun drawBolt(canvas: Canvas, x: Float, cy: Float, s: Float, color: Int) {
        paint.color = color
        paint.style = Paint.Style.FILL
        val p = Path().apply {
            moveTo(x + s * 0.45f, cy - s * 0.45f)
            lineTo(x + s * 0.1f, cy + s * 0.05f)
            lineTo(x + s * 0.35f, cy + s * 0.05f)
            lineTo(x + s * 0.25f, cy + s * 0.45f)
            lineTo(x + s * 0.6f, cy - s * 0.05f)
            lineTo(x + s * 0.35f, cy - s * 0.05f)
            close()
        }
        canvas.drawPath(p, paint)
    }

    private fun blend(a: Int, b: Int, t: Float): Int = Color.argb(
        255,
        (Color.red(a) + (Color.red(b) - Color.red(a)) * t).toInt(),
        (Color.green(a) + (Color.green(b) - Color.green(a)) * t).toInt(),
        (Color.blue(a) + (Color.blue(b) - Color.blue(a)) * t).toInt(),
    )
}
