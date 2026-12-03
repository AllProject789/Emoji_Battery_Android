import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../ad_keys.dart';
import 'firebase_config_source.dart';
import 'storage_service.dart';

/// Bundled defaults → validated last-good cache → Firebase cached/real-time JSON.
class RemoteConfigService {
  RemoteConfigService._();

  static const localAssetPath = 'assets/config/remote_config.json';
  static const parameterKey = 'EMOJI_BATTERY';
  static final revision = ValueNotifier<int>(0);
  static final _lifecycle = _ConfigLifecycle();
  static StreamSubscription<Set<String>>? _updates;
  static RemoteConfigSource? _source;
  static Future<void>? _refreshing;
  static Future<void> _pendingUpdate = Future.value();
  static Map<String, dynamic> _bundled = _defaults;
  static Future<void>? readyFuture;

  /// Ads wait for the first fetch/activation; the Flutter splash can render meanwhile.
  static Future<void>? initialFetchFuture;

  static const Map<String, dynamic> _defaults = {
    'initialFlowAds': <String, dynamic>{},
    'preloadAds': <String, dynamic>{},
    'googleAdsPriority': <String, dynamic>{},
    // Event names / on-off switches, same keys and Android defaults as nutrition_tracker's `event_key` section.
    'event_key': <String, dynamic>{
      'FBFreeTrial': 'trial',
      'FBSubscription': 'subscription',
      'FirebaseFreeTrial': 'FreeTrialTest',
      'FirebaseSubscribe': 'SubscribePurchase',
      'isFBAdsImpression': true,
      'isFBFreeTrial': true,
      'isFBSubscribe': true,
      'isFirebaseFreeTrial': true,
      'isFirebaseSubscribe': true,
    },
  };
  static Map<String, dynamic> _config = _defaults;

  /// Load defaults without network access. [loadJson] also supports isolated tests.
  static Future<void> initialize({Future<String> Function()? loadJson}) {
    return readyFuture = _load(loadJson ?? () => rootBundle.loadString(localAssetPath));
  }

  static Future<void> _load(Future<String> Function() loadJson) async {
    try {
      final decoded = jsonDecode(await loadJson());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Remote Config must be a JSON object');
      }
      final next = <String, dynamic>{..._defaults, ...decoded};
      for (final section in _defaults.keys) {
        if (next[section] is! Map<String, dynamic>) {
          throw FormatException('$section must be a JSON object');
        }
      }
      _bundled = next;
      _publish(next);
    } catch (error) {
      debugPrint('[RemoteConfig] Keeping fallback config: $error');
    }
  }

  static void _publish(Map<String, dynamic> next) {
    if (mapEquals(_config, next) || jsonEncode(_config) == jsonEncode(next)) return;
    _config = next;
    revision.value++;
  }

  /// Uses cached values immediately; ads await [initialFetchFuture] before SDK startup.
  static Future<void> connect({RemoteConfigSource? source}) async {
    await disconnect();
    await readyFuture;
    try {
      final cached = StorageService.lastGoodRemoteConfig;
      if (cached != null) _applyRemote(cached);
      if (source == null && Firebase.apps.isEmpty) return;
      final backend = source ?? FirebaseConfigSource(parameterKey);
      _source = backend;
      await backend.configure(jsonEncode(_bundled));
      if (_source != backend) return;
      if (backend.hasRemoteValue) _applyRemote(backend.activeJson);
      _updates = backend.updates.listen((keys) {
        if (!keys.contains(parameterKey)) return;
        _pendingUpdate = _pendingUpdate.then((_) async {
          try {
            await backend.activate();
            if (_source == backend) _applyRemote(backend.activeJson);
          } catch (error) {
            debugPrint('[RemoteConfig] Live update unavailable: $error');
          }
        });
      }, onError: (Object error) => debugPrint('[RemoteConfig] Listener unavailable: $error'));
      WidgetsBinding.instance.addObserver(_lifecycle);
      initialFetchFuture = refresh().timeout(
        const Duration(seconds: 8),
        onTimeout: () => debugPrint('[RemoteConfig] Initial fetch timed out; using current config'),
      );
    } catch (error) {
      debugPrint('[RemoteConfig] Using offline defaults/cache: $error');
    }
  }

  /// Resume/startup fallback; real-time publishes activate independently of fetch intervals.
  static Future<void> refresh() => _refreshing ??= _fetch().whenComplete(() => _refreshing = null);

  static Future<void> _fetch() async {
    final backend = _source;
    if (backend == null) return;
    try {
      await backend.fetchAndActivate();
      if (_source == backend) _applyRemote(backend.activeJson);
    } catch (error) {
      debugPrint('[RemoteConfig] Fetch unavailable; keeping current config: $error');
    }
  }

  static bool _applyRemote(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) throw const FormatException('Expected a JSON object');
      if (!_defaults.keys.any(decoded.containsKey)) throw const FormatException('Missing config sections');
      final next = <String, dynamic>{};
      for (final name in _defaults.keys) {
        final section = decoded[name];
        if (decoded.containsKey(name) && section is! Map<String, dynamic>) {
          throw FormatException('Invalid $name section');
        }
        // Remote preloads are opt-in: omitted keys must not enable an early request
        // just because this build's bundled config contains them.
        next[name] = <String, dynamic>{
          if (name != 'preloadAds') ..._bundled[name] as Map<String, dynamic>,
          ...?section as Map<String, dynamic>?,
        };
      }
      for (final key in AdKey.values) {
        for (final name in ['initialFlowAds', 'preloadAds']) {
          final value = (next[name] as Map)[key.key];
          if ((next[name] as Map).containsKey(key.key) && value is! bool) {
            throw FormatException('Invalid flag ${key.key}');
          }
        }
        final priority = (next['googleAdsPriority'] as Map)[key.key];
        if (priority != null &&
            (priority is! List || priority.isEmpty || priority.any((v) => v is! int || v < 1 || v > 3))) {
          throw FormatException('Invalid priority ${key.key}');
        }
      }
      final flow = next['initialFlowAds'] as Map;
      for (final flag in const ['nat_home_repeat', 'reloadOnScrollHome']) {
        if (flow.containsKey(flag) && flow[flag] is! bool) throw FormatException('Invalid flag $flag');
      }
      for (final key in flow.keys.cast<String>()) {
        if (!key.endsWith('_count') &&
            !{'int_spl_wait', 'open_away_sec', 'open_gap_sec', 'subscription_Close_Icon_Show_Time'}.contains(key)) {
          continue;
        }
        final value = int.tryParse('${flow[key]}');
        final allowZero = key == 'open_away_sec' || key == 'open_gap_sec' || key == 'subscription_Close_Icon_Show_Time';
        if (value == null || value < (allowZero ? 0 : 1)) throw FormatException('Invalid number $key');
      }
      _publish(next);
      unawaited(StorageService.setLastGoodRemoteConfig(raw).catchError((Object _) {}));
      return true;
    } catch (error) {
      debugPrint('[RemoteConfig] Rejected invalid update; keeping current config: $error');
      return false;
    }
  }

  static Future<void> disconnect() async {
    WidgetsBinding.instance.removeObserver(_lifecycle);
    _source = null;
    await _updates?.cancel();
    _updates = null;
    _refreshing = null;
    initialFetchFuture = null;
    _pendingUpdate = Future.value();
  }

  static Map<String, dynamic> _section(String name) =>
      Map<String, dynamic>.unmodifiable(_config[name] as Map<String, dynamic>);

  /// Raw JSON of the shared `EVENTS_CURRENCY_VALUE_TODAY_FACEBOOK` rate table (Firebase, top-level parameter
  /// beside [parameterKey]). `'{}'` = no conversion (offline, not published, Firebase not ready, tests).
  static String get eventsCurrencyValueTodayFacebook {
    try {
      if (Firebase.apps.isEmpty) return '{}';
      final raw = FirebaseRemoteConfig.instance.getString(eventsCurrencyTableKey);
      return raw.isNotEmpty ? raw : '{}';
    } catch (_) {
      return '{}';
    }
  }

  static String _eventName(String key, String fallback) {
    final value = _section('event_key')[key];
    return value is String && value.isNotEmpty ? value : fallback;
  }

  static bool _eventFlag(String key) => _section('event_key')[key] != false;

  /// Facebook trial / subscription event names and on-off switches (`event_key`), Android values.
  static String get fbTrialEventName => _eventName('FBFreeTrial', 'trial');
  static String get fbSubscriptionEventName => _eventName('FBSubscription', 'subscription');
  static bool get isFbFreeTrialEnabled => _eventFlag('isFBFreeTrial');
  static bool get isFbSubscribeEnabled => _eventFlag('isFBSubscribe');
  static bool get isFbAdsImpressionEnabled => _eventFlag('isFBAdsImpression');

  /// Firebase custom trial event fired next to the standard `purchase` event (Android, trial only).
  static String get firebaseFreeTrialEventName => _eventName('FirebaseFreeTrial', 'FreeTrialTest');
  static bool get isFirebaseFreeTrialEnabled => _eventFlag('isFirebaseFreeTrial');

  static Map<String, dynamic> getAdsFlowConfig() => _section('initialFlowAds');
  static Map<String, dynamic> getPreloadAdsConfig() => _section('preloadAds');

  static bool shouldShowAdForKey(String key) => getAdsFlowConfig()[key] == true;
  static bool shouldPreloadAdForKey(String key) => getPreloadAdsConfig()[key] == true;

  static bool get homeRepeatedNativesEnabled => (getAdsFlowConfig()['nat_home_repeat'] ?? true) == true;

  /// Remote key `reloadOnScrollHome` (initialFlowAds, default true). ON: scrolling Home FORWARD requests one native into
  /// the shared cache (never shown on the spot; the next slot/tab that needs one takes it), scrolling back requests
  /// nothing, and a repeated Home slot never re-requests just because it becomes visible again. OFF: scrolling requests
  /// nothing; slots only load when they first become visible (and retry as before).
  static bool get homeReloadOnScroll => (getAdsFlowConfig()['reloadOnScrollHome'] ?? true) == true;

  static int get homeNativeRowInterval {
    final count = getAdsFlowInt('nat_home_row_count');
    return count != null && count > 0 ? count : 6;
  }

  static int get backgroundsNativeRowInterval {
    final count = getAdsFlowInt('nat_bg_count');
    return count != null && count > 0 ? count : 3;
  }

  static int? getAdsFlowInt(String name) {
    final value = getAdsFlowConfig()[name];
    return value is int ? value : int.tryParse('$value');
  }

  static int getAdsFlowCountForKey(String key) {
    final count = getAdsFlowInt('${key}_count');
    return count != null && count > 1 ? count : 1;
  }

  /// How long the splash waits for its interstitial (SDK start + load) before moving on. Default 10 s.
  static int getInterstitialWaitSeconds() {
    final seconds = getAdsFlowInt('int_spl_wait');
    return seconds != null && seconds > 0 ? seconds : 10;
  }

  /// Auto paywall over Home on every open after the first session (`initialFlowAds.paywall_app_open`, default on).
  static bool shouldShowPaywallOnOpen() => getAdsFlowConfig()['paywall_app_open'] != false;

  /// Minimum time away; zero shows Welcome Back on every genuine background return. Default 10 s.
  static int getAppOpenAwaySeconds() {
    final seconds = getAdsFlowInt('open_away_sec');
    return seconds != null && seconds >= 0 ? seconds : 10;
  }

  /// Seconds the paywall's close X stays hidden (key `subscription_Close_Icon_Show_Time`, 0 = immediately). Default 3.
  static int getPaywallCloseDelaySeconds() {
    final seconds = getAdsFlowInt('subscription_Close_Icon_Show_Time');
    return seconds != null && seconds >= 0 ? seconds : 3;
  }

  /// Minimum gap (default 15 s) between any full-screen ad and the app-open ad on return.
  static int getAppOpenGapSeconds() {
    final seconds = getAdsFlowInt('open_gap_sec');
    return seconds != null && seconds >= 0 ? seconds : 15;
  }

  /// Exact one-based tier sequence; missing/empty lists use the default [1, 2, 3].
  static List<int> getGoogleAdsPriorityForKey(String key) {
    final value = _section('googleAdsPriority')[key];
    if (value is List) {
      final positions = value.map((entry) => int.tryParse('$entry')).whereType<int>().where((entry) => entry > 0);
      final result = positions.toSet().toList();
      if (result.isNotEmpty) return result;
    }
    return const [1, 2, 3];
  }
}

class _ConfigLifecycle with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(RemoteConfigService.refresh());
  }
}
