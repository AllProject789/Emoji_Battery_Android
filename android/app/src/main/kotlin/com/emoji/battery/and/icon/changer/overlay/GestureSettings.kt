package com.emoji.battery.and.icon.changer.overlay

import org.json.JSONObject

class GestureSettings(private val json: JSONObject = JSONObject()) {
    val enabled get() = json.optBoolean("enabled", false)
    fun action(gesture: String): String = json.optString(gesture, when (gesture) {
        "down" -> "notifications"
        "right" -> "quick_settings"
        else -> "none"
    })
    fun app(gesture: String): String? = json.optString("${gesture}App").takeIf { it.isNotBlank() && it != "null" }
}
