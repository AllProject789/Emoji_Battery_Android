import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../model/catalog_item.dart';
import '../../model/gesture_config.dart';
import '../../model/status_bar_config.dart';
import '../asset_index.dart';
import '../mock_catalog.dart';

/// Dart side of the `battery_overlay` MethodChannel (Kotlin: MainActivity + overlay/*).
/// Every call is a safe no-op on non-Android platforms.
class OverlayService {
  OverlayService._();

  static const _ch = MethodChannel('battery_overlay');

  static bool get _supported => Platform.isAndroid;

  static Future<T?> _call<T>(String method, [Object? args]) async {
    if (!_supported) return null;
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Is our AccessibilityService switched on in system settings?
  static Future<bool> isServiceEnabled() async => await _call<bool>('isServiceEnabled') ?? false;

  static Future<bool> collapseNativeAd(String id) async => await _call<bool>('collapseNativeAd', id) ?? false;

  /// The native paywall has committed its first rendered frame. Keep the previous screen visible until then.
  static Future<bool> waitForPaywallFrame() async =>
      !_supported || (await _call<bool>('waitForPaywallFrame').timeout(const Duration(seconds: 9)) ?? false);

  /// Makes RevenueCat's native paywall view invisible right before the paywall route closes.
  static Future<void> hidePaywallView() => _call('hidePaywallView');

  static Future<bool> preparePaywallImages(String offeringId) async =>
      !_supported ||
      (await _call<bool>(
            'preparePaywallImages',
            offeringId,
          ).timeout(const Duration(seconds: 9), onTimeout: () => false) ??
          false);

  /// Opens Settings → Accessibility so the user can switch "Emoji Battery" on.
  /// true on phones that kill the overlay when the app is swiped away (Xiaomi / Redmi / POCO, OPPO, vivo…).
  static Future<bool> needsBackgroundSetup() async => await _call<bool>('needsBackgroundSetup') ?? false;

  /// Xiaomi Autostart state: true allowed, false blocked, null = not Xiaomi / unknown.
  static Future<bool?> autostartAllowed() => _call<bool>('autostartAllowed');

  /// Opens the phone's Autostart / background page for this app (App info as the fallback).
  static Future<bool> openBackgroundSettings() async => await _call<bool>('openBackgroundSettings') ?? false;

  static Future<void> openAccessibilitySettings() => _call('openAccessibilitySettings');

  /// System App info page of this app (Uninstall is one tap away there).
  static Future<void> openAppSettings() => _call('openAppSettings');

  /// Launcher shortcut that started the app (`explore` / `uninstall`), once; null for a normal launch.
  static Future<String?> takeLaunchAction() => _call<String>('takeLaunchAction');

  /// The app was already running and a launcher shortcut brought it forward (Kotlin pushes `launchAction`).
  static void listenForLaunchActions(void Function(String action) onAction) {
    if (!_supported) return;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'launchAction' && call.arguments is String) onAction(call.arguments as String);
      return null;
    });
  }

  /// In-app on/off switch (keeps the permission, just hides/shows the overlay).
  static Future<void> setEnabled(bool on) => _call('setEnabled', on);

  /// Temporarily hide all overlay windows above a full-screen ad; never changes the saved on/off switch.
  static Future<void> setFullScreenAdShowing(bool showing) => _call('setFullScreenAdShowing', showing);

  /// While the Sticker screen is open the app draws the draft stickers itself; hide the overlay's copies.
  static Future<void> setStickerEditing(bool on) => _call('setStickerEditing', on);

  /// Dynamic Island screen: the native overlay draws this draft live (not saved); null ends the preview.
  static Future<void> previewIsland(StatusBarConfig? draft, {bool charging = false}) =>
      _call('previewIsland', draft == null ? null : jsonEncode({...buildPayload(draft), 'previewCharging': charging}));

  static Future<void> setNotAllowedApps(Set<String> packages) => _call('setNotAllowedApps', packages.toList());

  static Future<void> setGestures(GestureConfig value) => _call('setGestures', jsonEncode(value.toJson()));

  static Future<List<Map<String, String>>> launchableApps() async {
    final apps = await _call<List<dynamic>>('listLaunchableApps') ?? [];
    return apps.map((app) => Map<String, String>.from(app as Map)).toList();
  }

  static final Map<String, Uint8List?> _iconCache = {};

  /// Launcher icon (PNG bytes) of an installed app; cached.
  static Future<Uint8List?> appIcon(String package) async {
    if (_iconCache.containsKey(package)) return _iconCache[package];
    final bytes = await _call<Uint8List>('getAppIcon', package);
    return _iconCache[package] = bytes;
  }

  /// Sends the applied config + resolved art to the native overlay.
  static Future<void> applyConfig(StatusBarConfig c) async {
    await _call('applyConfig', jsonEncode(buildPayload(c)));
    await refreshNetworkLabel();
  }

  /// Detected mobile-data generation ("4G"…), null on Wi-Fi/offline. Drives the in-app preview.
  static final Rxn<String> networkLabel = Rxn<String>();

  static Future<void> refreshNetworkLabel() async => networkLabel.value = await _call<String>('networkType');

  /// `{config, battery, emoji, background, animation, notch}` — each item is
  /// `{asset, emoji, color}` so the native side needs no catalog. Mirrors OverlayRender.kt.
  static Map<String, dynamic> buildPayload(StatusBarConfig c) {
    Map<String, dynamic>? item(String? id) {
      if (id == null) return null;
      final CatalogItem? it = MockCatalog.byId(id);
      if (it == null) return null;
      return {'asset': it.assetPath, 'emoji': it.fallbackEmoji, 'color': it.color.toARGB32()};
    }

    final batteryId = c.trollEnabled ? (c.trollTemplateId ?? c.batteryId) : c.batteryId;
    return {
      'locale': Get.locale?.languageCode ?? 'en',
      'chargingLabel': 'Charging'.tr,
      'config': c.toJson(),
      'battery': item(batteryId),
      'emoji': item(c.emojiId),
      'background': item(c.backgroundId),
      'animation': c.animationEnabled ? item(c.animationId) : null,
      'notch': c.notchEnabled ? item(c.notchId) : null,
      'stickers': [
        if (c.stickersEnabled)
          for (final st in c.stickers)
            if (item(st.id) case final it?) {...it, 'x': st.x, 'y': st.y, 'size': st.sizeDp, 'rotation': st.rotation},
      ],
      'island': c.islandEnabled
          ? {
              'pendant': c.islandShowPendant ? item(c.islandPendantId) : null,
              'left': item(c.islandLeftId),
              'right': item(c.islandRightId),
            }
          : null,
      'pets': [
        if (c.petsEnabled)
          for (final id in c.pets)
            if (item(id) case final it?)
              {
                ...it,
                'animated': AssetIndex.isAnimated(it['asset'] as String),
                'frames': ?petFramesBase(it['asset'] as String),
              },
      ],
    };
  }

  /// Pose frames for sprite pets: `assets/images/pets/<cat>/<name>.webp` →
  /// `assets/images/pet_frames/<cat>/<name>_` when `<name>_1.webp` exists there. The native
  /// overlay then draws real poses (run / sit / jump / pose) instead of looping one image.
  static String? petFramesBase(String asset) {
    final m = RegExp(r'^assets/images/pets/([^/]+)/([^/]+)\.[a-z]+$').firstMatch(asset);
    if (m == null) return null;
    final dir = 'assets/images/pet_frames/${m[1]}/';
    final base = '$dir${m[2]}_';
    final has = AssetIndex.imagesIn(dir).any((p) => p == '${base}1.webp');
    return has ? base : null;
  }
}
