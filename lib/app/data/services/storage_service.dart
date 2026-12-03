import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../model/status_bar_config.dart';
import '../../model/gesture_config.dart';

/// Thin static wrapper over SharedPreferences (same role as HiveService in
/// nutrition_tracker). Call [init] once in main() before runApp.
class StorageService {
  StorageService._();

  static late SharedPreferences _p;

  static const _onboardingDone = 'onboarding_done';
  static const _languageCode = 'language_code';
  static const _favorites = 'favorites';
  static const _unlocked = 'unlocked_items';
  static const _overlayOn = 'overlay_on';
  static const _statusBarConfig = 'status_bar_config';
  static const _notAllowedApps = 'not_allowed_apps';
  static const _hasAppliedBattery = 'has_applied_battery';
  static const _hasShownReviewPrompt = 'has_shown_review_prompt';
  static const _notificationPermissionRequested = 'notification_permission_requested';

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
  }

  static String? get lastGoodRemoteConfig => _p.getString('last_good_remote_config');
  static Future<void> setLastGoodRemoteConfig(String json) async => _p.setString('last_good_remote_config', json);

  static GestureConfig get gestures {
    try {
      return GestureConfig.fromJson(jsonDecode(_p.getString('gestures') ?? '{}') as Map<String, dynamic>);
    } catch (_) {
      return const GestureConfig();
    }
  }

  static Future<void> setGestures(GestureConfig value) => _p.setString('gestures', jsonEncode(value.toJson()));

  // First run
  static bool get onboardingDone => _p.getBool(_onboardingDone) ?? false;
  static Future<void> setOnboardingDone() => _p.setBool(_onboardingDone, true);

  static String? get languageCode => _p.getString(_languageCode);
  static Future<void> setLanguageCode(String code) => _p.setString(_languageCode, code);
  static String? get englishRegion => _p.getString('english_region');
  static Future<void> setEnglishRegion(String code) => _p.setString('english_region', code);

  // First successful battery Apply → one review invitation on Home.
  static bool get hasAppliedBattery => _p.getBool(_hasAppliedBattery) ?? false;
  static Future<void> setHasAppliedBattery() => _p.setBool(_hasAppliedBattery, true);

  /// Last premium status RevenueCat reported (so crown/ads/paywall are right from the first frame, even offline).
  static bool get premiumCached => _p.getBool('premium_cached') ?? false;
  static Future<void> setPremiumCached(bool v) => _p.setBool('premium_cached', v);

  /// The Home "keep running in background" card (Xiaomi & co.) was closed with X or its Setup was opened.
  static bool get keepAliveCardDone => _p.getBool('keep_alive_card_done') ?? false;
  static Future<void> setKeepAliveCardDone() => _p.setBool('keep_alive_card_done', true);

  static bool get hasShownReviewPrompt => _p.getBool(_hasShownReviewPrompt) ?? false;
  static Future<void> setHasShownReviewPrompt() => _p.setBool(_hasShownReviewPrompt, true);

  /// Battery Troll scroll-down hand: gone for good once the user has scrolled the list.
  static bool get scrollHintSeen => _p.getBool('scroll_hint_seen') ?? false;
  static Future<void> setScrollHintSeen() => _p.setBool('scroll_hint_seen', true);

  /// The OS notification prompt is only ever shown once by the app (see NotificationService.requestPermissionOnce).
  static bool get notificationPermissionRequested => _p.getBool(_notificationPermissionRequested) ?? false;
  static Future<void> setNotificationPermissionRequested() => _p.setBool(_notificationPermissionRequested, true);

  static DateTime? get oneHourReminderFireTime {
    final value = _p.getInt('one_hour_reminder_fire_time');
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  static Future<void> setOneHourReminderFireTime(DateTime? value) async {
    if (value == null) {
      await _p.remove('one_hour_reminder_fire_time');
    } else {
      await _p.setInt('one_hour_reminder_fire_time', value.millisecondsSinceEpoch);
    }
  }

  static bool get oneHourReminderComplete => _p.getBool('one_hour_reminder_complete') ?? false;
  static Future<void> completeOneHourReminder() async => _p.setBool('one_hour_reminder_complete', true);

  // Sets
  static Set<String> get favorites => (_p.getStringList(_favorites) ?? const []).toSet();
  static Future<void> setFavorites(Set<String> ids) => _p.setStringList(_favorites, ids.toList());

  static Set<String> get unlocked => (_p.getStringList(_unlocked) ?? const []).toSet();
  static Future<void> setUnlocked(Set<String> ids) => _p.setStringList(_unlocked, ids.toList());

  static Set<String> get notAllowedApps => (_p.getStringList(_notAllowedApps) ?? const []).toSet();
  static Future<void> setNotAllowedApps(Set<String> pkgs) => _p.setStringList(_notAllowedApps, pkgs.toList());

  // Pet positions: zero-based indices; position 0 is always free.
  static bool get hasStoredPetPositions => _p.containsKey('unlocked_pet_positions');
  static Set<int> get unlockedPetPositions => {
    0,
    for (final value in _p.getStringList('unlocked_pet_positions') ?? const <String>[])
      if (int.tryParse(value) case final int index)
        if (index > 0 && index < StatusBarConfig.maxPets) index,
  };

  static Future<void> setUnlockedPetPositions(Set<int> positions) =>
      _p.setStringList('unlocked_pet_positions', positions.map((index) => '$index').toList());

  // In-app overlay on/off switch (permission is read live from Android)
  /// Off until the first Apply (Home switch shows OFF right after the permission is granted).
  static bool get overlayOn => _p.getBool(_overlayOn) ?? false;
  static Future<void> setOverlayOn(bool v) => _p.setBool(_overlayOn, v);

  // Applied status bar config
  static StatusBarConfig get statusBarConfig {
    final raw = _p.getString(_statusBarConfig);
    if (raw == null) return const StatusBarConfig();
    try {
      return StatusBarConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const StatusBarConfig();
    }
  }

  static Future<void> setStatusBarConfig(StatusBarConfig c) => _p.setString(_statusBarConfig, jsonEncode(c.toJson()));
}
