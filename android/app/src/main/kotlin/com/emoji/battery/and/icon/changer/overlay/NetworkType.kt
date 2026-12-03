package com.emoji.battery.and.icon.changer.overlay

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.telephony.TelephonyCallback
import android.telephony.TelephonyDisplayInfo
import android.telephony.TelephonyManager
import java.util.concurrent.Executor

/**
 * Real mobile-data generation for the status-bar "data" label ("2G".."5G"), with NO runtime permission.
 * Returns null when not on mobile data (Wi-Fi / offline), like the system status bar.
 * 0) Android 12+: the system's display info (what the real status bar uses). 5G non-standalone reports the
 *    network as LTE with an NR_NSA *override*, so without this a 5G phone shows "4G" (seen on a Redmi, Jio/Airtel).
 * 1) the radio's published `gsm.network.type` system property (e.g. "LTE", "NR"),
 * 2) otherwise an estimate from the link's downstream bandwidth.
 */
object NetworkType {
    /** Latest 5G override from [watch] (Android 12+, no permission needed there). */
    @Volatile private var fiveGOverride = false

    fun label(context: Context): String? = runCatching {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val caps = cm.getNetworkCapabilities(cm.activeNetwork) ?: return null
        if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) return null
        if (fiveGOverride) return "5G"
        fromSystemProperty() ?: estimate(caps)
    }.getOrNull()

    /**
     * Follows the system's display info so NR_NSA / mmWave / NR Advanced show as 5G. Calls [onChange] (main thread)
     * when it flips. Returns a handle for [unwatch], or null below Android 12 / when telephony is unavailable.
     */
    fun watch(context: Context, onChange: () -> Unit): Any? {
        if (Build.VERSION.SDK_INT < 31) return null
        return runCatching {
            val tm = context.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            val callback = object : TelephonyCallback(), TelephonyCallback.DisplayInfoListener {
                override fun onDisplayInfoChanged(info: TelephonyDisplayInfo) {
                    val fiveG = info.overrideNetworkType in setOf(
                        TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NR_NSA,
                        @Suppress("DEPRECATION") TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NR_NSA_MMWAVE,
                        TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NR_ADVANCED,
                    ) || info.networkType == TelephonyManager.NETWORK_TYPE_NR
                    if (fiveG != fiveGOverride) {
                        fiveGOverride = fiveG
                        onChange()
                    }
                }
            }
            val main: Executor = context.mainExecutor
            tm.registerTelephonyCallback(main, callback)
            tm to callback
        }.getOrNull()
    }

    fun unwatch(handle: Any?) {
        if (Build.VERSION.SDK_INT < 31) return
        val pair = handle as? Pair<*, *> ?: return
        val tm = pair.first as? TelephonyManager ?: return
        val callback = pair.second as? TelephonyCallback ?: return
        runCatching { tm.unregisterTelephonyCallback(callback) }
    }

    /** "LTE,Unknown" (one entry per SIM) → best generation found. */
    private fun fromSystemProperty(): String? {
        val raw = runCatching {
            Runtime.getRuntime().exec(arrayOf("getprop", "gsm.network.type"))
                .inputStream.bufferedReader().use { it.readText() }
        }.getOrNull() ?: return null
        val ranks = raw.split(',').mapNotNull { generation(it.trim().uppercase()) }
        return ranks.maxByOrNull { it[0] }
    }

    private fun generation(t: String): String? = when {
        t.isEmpty() || t == "UNKNOWN" -> null
        t.startsWith("NR") -> "5G"
        t.startsWith("LTE") || t == "IWLAN" -> "4G"
        t in setOf("UMTS", "HSDPA", "HSUPA", "HSPA", "HSPA+", "HSPAP", "EVDO-0", "EVDO-A", "EVDO-B", "EHRPD", "TD-SCDMA", "TD_SCDMA") -> "3G"
        t in setOf("GPRS", "EDGE", "CDMA", "1XRTT", "CDMA - 1XRTT", "IDEN", "GSM") -> "2G"
        else -> null
    }

    private fun estimate(caps: NetworkCapabilities): String {
        val kbps = caps.linkDownstreamBandwidthKbps
        return when {
            kbps >= 1_000_000 -> "5G"
            kbps >= 15_000 -> "4G"
            kbps >= 500 -> "3G"
            else -> "2G"
        }
    }
}
