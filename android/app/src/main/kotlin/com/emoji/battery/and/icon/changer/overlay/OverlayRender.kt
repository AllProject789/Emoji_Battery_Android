package com.emoji.battery.and.icon.changer.overlay

import org.json.JSONObject

/** One visual item resolved by Flutter: real PNG (Flutter asset path) + drawn fallback. */
data class RenderItem(val asset: String?, val emoji: String?, val color: Int)

/** A sticker on the screen: x = centre as fraction of width, y = centre dp from top, size dp, rotation deg. */
/** A Pet On Screen character; [animated] = GIF/WebP (walk cycle), else the overlay hops the PNG. */
data class PetRender(val item: RenderItem, val animated: Boolean, val frames: String? = null)

/** Dynamic Island art (null when the island is off). */
data class IslandRender(val pendant: RenderItem?, val left: RenderItem?, val right: RenderItem?)

data class StickerRender(val item: RenderItem, val x: Float, val y: Float, val size: Float, val rotation: Float)

/**
 * Parsed render payload. Mirrors Flutter's OverlayService.buildPayload():
 * `{ "config": StatusBarConfig.toJson(), "battery": item, "emoji": item, "background": item,
 *    "animation": item, "notch": item }` where item = `{asset, emoji, color}`.
 */
class OverlayRender(json: JSONObject?) {
    val localeCode: String = json?.optString("locale", "en") ?: "en"
    val chargingLabel: String = json?.optString("chargingLabel", "Charging") ?: "Charging"

    private val c: JSONObject = json?.optJSONObject("config") ?: JSONObject()

    val battery: RenderItem? = item(json, "battery")
    val emoji: RenderItem? = item(json, "emoji")
    val background: RenderItem? = item(json, "background")
    val animation: RenderItem? = item(json, "animation")
    val notch: RenderItem? = item(json, "notch")
    val stickers: List<StickerRender> = json?.optJSONArray("stickers")?.let { a ->
        (0 until a.length()).mapNotNull { i ->
            val o = a.optJSONObject(i) ?: return@mapNotNull null
            StickerRender(
                item = RenderItem(
                    asset = o.optString("asset").takeIf { it.isNotEmpty() },
                    emoji = o.optString("emoji").takeIf { it.isNotEmpty() },
                    color = o.optLong("color", 0xFFFF8FC7).toInt(),
                ),
                x = o.optDouble("x", 0.5).toFloat(),
                y = o.optDouble("y", 110.0).toFloat(),
                size = o.optDouble("size", 80.0).toFloat(),
                rotation = o.optDouble("rotation", 0.0).toFloat(),
            )
        }
    } ?: emptyList()
    val pets: List<PetRender> = json?.optJSONArray("pets")?.let { a ->
        (0 until a.length()).mapNotNull { i ->
            val o = a.optJSONObject(i) ?: return@mapNotNull null
            PetRender(
                item = RenderItem(
                    asset = o.optString("asset").takeIf { it.isNotEmpty() },
                    emoji = o.optString("emoji").takeIf { it.isNotEmpty() },
                    color = o.optLong("color", 0xFFFF8FC7).toInt(),
                ),
                animated = o.optBoolean("animated", false),
                frames = o.optString("frames").takeIf { it.isNotEmpty() },
            )
        }
    } ?: emptyList()
    val petSizeDp = c.optDouble("petSizeDp", 72.0).toFloat()

    val island: IslandRender? = json?.optJSONObject("island")?.let { o ->
        IslandRender(item(o, "pendant"), item(o, "left"), item(o, "right"))
    }
    val islandResident = c.optBoolean("islandResident", true)
    val islandCharging = c.optBoolean("islandCharging", true)
    val islandOffsetX = c.optDouble("islandOffsetX", 0.0).toFloat()
    val islandOffsetY = c.optDouble("islandOffsetY", 0.0).toFloat()
    val islandScale = c.optDouble("islandScale", 1.0).toFloat()

    val heightDp = c.optDouble("heightDp", 36.0).toFloat()
    val leftMarginDp = c.optDouble("leftMarginDp", 16.0).toFloat()
    val rightMarginDp = c.optDouble("rightMarginDp", 16.0).toFloat()
    val batterySizeDp = c.optDouble("batterySizeDp", 40.0).toFloat()
    val emojiSizeDp = c.optDouble("emojiSizeDp", 28.0).toFloat()
    val showPercent = c.optBoolean("showPercent", true)
    val percentColor = c.optLong("percentColor", 0xFF1A1A2E).toInt()
    val iconColor = c.optLong("iconColor", 0xFF1A1A2E).toInt()
    val backgroundColor: Int? = if (c.has("backgroundColor") && !c.isNull("backgroundColor")) {
        c.optLong("backgroundColor").toInt()
    } else null
    val hiddenIcons: Set<String> = c.optJSONArray("hiddenIcons")?.let { a ->
        (0 until a.length()).map { a.getString(it) }.toSet()
    } ?: emptySet()

    // Per-icon screens (Dart: iconSizes / iconColors keyed by StatusIcon name, + date & data).
    private val iconSizes: JSONObject? = c.optJSONObject("iconSizes")
    private val iconColors: JSONObject? = c.optJSONObject("iconColors")
    val showDate = c.optBoolean("showDate", false)
    val dateFormat: String = c.optString("dateFormat", "full")
    val dateStyle: String = c.optString("dateStyle", "regular")
    val dataType: String = c.optString("dataType", "Auto").ifEmpty { "Auto" }

    /** Icon size in dp (Dart StatusBarConfig.defaultIconSizeDp = 16). */
    fun sizeDp(icon: String): Float =
        if (iconSizes?.has(icon) == true) iconSizes.optDouble(icon, 16.0).toFloat() else 16f

    fun color(icon: String): Int =
        if (iconColors?.has(icon) == true) iconColors.optLong(icon).toInt() else iconColor

    val trollEnabled = c.optBoolean("trollEnabled", false)
    val trollPercent = c.optInt("trollPercent", 100)
    val animationEnabled = c.optBoolean("animationEnabled", false)
    val animationSizeDp = c.optDouble("animationSizeDp", 40.0).toFloat()
    val notchEnabled = c.optBoolean("notchEnabled", false)

    /** Matches Dart's StatusIcon enum names. */
    fun visible(icon: String) = !hiddenIcons.contains(icon)

    private companion object {
        fun item(json: JSONObject?, key: String): RenderItem? {
            val o = json?.optJSONObject(key) ?: return null
            return RenderItem(
                asset = o.optString("asset").takeIf { it.isNotEmpty() },
                emoji = o.optString("emoji").takeIf { it.isNotEmpty() },
                color = o.optLong("color", 0xFFFF8FC7).toInt(),
            )
        }
    }
}
