package com.emoji.battery.and.icon.changer.overlay

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * Native-side persistence for the overlay. Flutter writes here through the
 * `battery_overlay` MethodChannel (see OverlayChannel); the AccessibilityService reads it,
 * so the overlay keeps working after the Flutter app is closed / killed.
 */
object OverlayStore {
    private const val PREFS = "battery_overlay"
    private const val KEY_PAYLOAD = "payload"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_NOT_ALLOWED = "not_allowed"

    private fun prefs(ctx: Context): SharedPreferences =
        ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun gestures(ctx: Context): GestureSettings = GestureSettings(runCatching {
        JSONObject(prefs(ctx).getString("gestures", "{}") ?: "{}")
    }.getOrDefault(JSONObject()))

    fun setGestures(ctx: Context, json: String) = prefs(ctx).edit().putString("gestures", json).apply()

    /** Render payload JSON built by Flutter (OverlayService.buildPayload). */
    fun payload(ctx: Context): JSONObject? =
        prefs(ctx).getString(KEY_PAYLOAD, null)?.let { runCatching { JSONObject(it) }.getOrNull() }

    fun setPayload(ctx: Context, json: String) = prefs(ctx).edit().putString(KEY_PAYLOAD, json).apply()

    /** User's in-app "Enable or disable the emoji battery" switch (permission stays granted). */
    fun enabled(ctx: Context): Boolean = prefs(ctx).getBoolean(KEY_ENABLED, true)

    fun setEnabled(ctx: Context, v: Boolean) = prefs(ctx).edit().putBoolean(KEY_ENABLED, v).apply()

    /** Package names where the overlay hides (Not-Allowed Apps screen). */
    fun notAllowed(ctx: Context): Set<String> {
        val raw = prefs(ctx).getString(KEY_NOT_ALLOWED, null) ?: return emptySet()
        return runCatching {
            val arr = JSONArray(raw)
            (0 until arr.length()).map { arr.getString(it) }.toSet()
        }.getOrDefault(emptySet())
    }

    fun setNotAllowed(ctx: Context, pkgs: List<String>) =
        prefs(ctx).edit().putString(KEY_NOT_ALLOWED, JSONArray(pkgs).toString()).apply()
}
