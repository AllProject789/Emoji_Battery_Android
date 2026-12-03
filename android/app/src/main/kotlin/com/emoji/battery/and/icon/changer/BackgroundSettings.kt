package com.emoji.battery.and.icon.changer

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings

/**
 * Phones whose system kills the app's process (and with it the Accessibility overlay) when the app is swiped away
 * from Recents, unless the user allows Autostart / unrestricted background. Xiaomi / Redmi / POCO (MIUI, HyperOS)
 * first; the other aggressive OEMs get their own "auto start" page where one exists, else App info.
 */
object BackgroundSettings {
    private val killers = setOf(
        "xiaomi", "redmi", "poco", "oppo", "realme", "oneplus", "vivo", "iqoo", "huawei", "honor",
        "tecno", "infinix", "itel", "meizu", "asus", "letv", "leeco",
    )

    private val brand: String
        get() = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase()

    fun needsSetup(): Boolean = killers.any { brand.contains(it) }

    private val xiaomi: Boolean
        get() = brand.contains("xiaomi") || brand.contains("redmi") || brand.contains("poco")

    /**
     * Xiaomi Autostart (MIUI app-op 10008): true = allowed, false = blocked. null = not Xiaomi / unreadable.
     * Without it HyperOS kills the app on swipe-away and Android never restarts the overlay until the next touch.
     */
    fun autostartAllowed(context: Context): Boolean? {
        if (!xiaomi) return null
        return runCatching {
            val ops = context.getSystemService(Context.APP_OPS_SERVICE) as android.app.AppOpsManager
            val m = android.app.AppOpsManager::class.java.getMethod(
                "checkOpNoThrow", Int::class.javaPrimitiveType, Int::class.javaPrimitiveType, String::class.java,
            )
            (m.invoke(ops, 10008, android.os.Process.myUid(), context.packageName) as Int) ==
                android.app.AppOpsManager.MODE_ALLOWED
        }.getOrNull()
    }

    /** Opens the best page this phone has for letting the app keep running. Returns false when none opened. */
    fun open(context: Context): Boolean {
        val pkg = context.packageName
        val candidates = buildList {
            if (brand.contains("xiaomi") || brand.contains("redmi") || brand.contains("poco")) {
                add(component("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"))
                add(
                    component("com.miui.powerkeeper", "com.miui.powerkeeper.ui.HiddenAppsConfigActivity")
                        .putExtra("package_name", pkg)
                        .putExtra("package_label", context.applicationInfo.loadLabel(context.packageManager)),
                )
            }
            if (brand.contains("oppo") || brand.contains("realme") || brand.contains("oneplus")) {
                add(component("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"))
                add(component("com.coloros.safecenter", "com.coloros.safecenter.startupapp.StartupAppListActivity"))
                add(component("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity"))
            }
            if (brand.contains("vivo") || brand.contains("iqoo")) {
                add(component("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"))
                add(component("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"))
            }
            if (brand.contains("huawei") || brand.contains("honor")) {
                add(component("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"))
            }
            if (brand.contains("asus")) {
                add(component("com.asus.mobilemanager", "com.asus.mobilemanager.autostart.AutoStartActivity"))
            }
            // Everyone: App info (battery / background settings live there).
            add(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg")))
        }
        for (intent in candidates) {
            try {
                context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: Exception) {
                // Not on this ROM / not exported: try the next one.
            }
        }
        return false
    }

    private fun component(pkg: String, cls: String) = Intent().setComponent(ComponentName(pkg, cls))
}
