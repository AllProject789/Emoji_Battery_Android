import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../theme/app_colors.dart';
import '../ad_ids.dart';
import '../ad_keys.dart';
import 'remote_config_service.dart';
import '../../routes/app_pages.dart';
import '../../Widgets/ad_loading_dialog.dart';
import 'app_state_service.dart';
import 'full_screen_ad_presentation.dart';
import 'overlay_service.dart';
import 'analytics_service.dart';
import 'analytics_events.dart';
import 'ad_waterfall.dart';
import 'adjust_events_service.dart';
import 'facebook_events_service.dart';

/// Result of showing a rewarded ad.
enum AdOutcome {
  /// User watched it → grant the reward.
  earned,

  /// User closed it early → no reward, stay where you are.
  dismissed,

  /// No ad could be shown (offline / no fill / ads off) → never block the user, let them continue.
  unavailable,
}

enum BatteryTapSource { home, viewMore }

/// All AdMob ads in one place: consent (UMP) → SDK init → configured preloads and on-demand full-screen ads,
/// plus `ready` for the banner / native widgets. Android only for now; on other platforms (and in widget tests,
/// where it is not registered) everything is a harmless no-op and the placeholders are shown.
///
/// Registered permanently in main(): `Get.put(AdService(), permanent: true)`; use [maybe] when it might be absent.
class AdService extends GetxService with WidgetsBindingObserver {
  AdLoadCancellation _loadCancellation = AdLoadCancellation();

  @override
  void onInit() {
    super.onInit();
    RemoteConfigService.revision.addListener(_onConfigChanged);
  }

  void _onConfigChanged() {
    _loadCancellation.cancel();
    _loadCancellation = AdLoadCancellation();
    _clearNativePool();
    _rewarded?.dispose();
    _rewarded = null;
    _interstitial?.dispose();
    _interstitial = null;
    _interstitialLoadedAt = null;
    _appOpen?.dispose();
    _appOpen = null;
    // Let cancelled loaders finish before beginning newly configured preloads.
    unawaited(
      Future<void>(() {
        if (isClosed || _loadCancellation.isCancelled || !ready.value) return;
        _rewardedFailed = false;
        _interstitialFailed = false;
        _appOpenFailed = false;
        for (final key in AdKey.values) {
          if (key.name.startsWith('native') && _preload(key)) preloadNative(key);
        }
        if (_preload(AdKey.interstitialSplash)) _loadInterstitial();
      }),
    );
  }

  static AdService get to => Get.find<AdService>();
  static AdService? get maybe => Get.isRegistered<AdService>() ? Get.find<AdService>() : null;

  /// SDK initialised and allowed to request ads.
  final RxBool ready = false.obs;

  static bool get supported => Platform.isAndroid;
  bool get isSupported => supported;

  /// Ads can be shown right now (premium users never see ads).
  bool get canShow => supported && ready.value && !AppStateService.to.isPremium.value;

  // ── Frequency caps ────────────────────────────────────────────────────────
  static const _appOpenExpiry = Duration(hours: 4);

  DateTime _lastFullScreen = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _pausedAt;
  bool _pausedForAd = false;
  bool _showing = false;
  bool _loadingFullScreen = false;
  bool get showingFullScreen => _showing || _loadingFullScreen;

  /// Ad Activity resumes must not discard the native/banner behind the loading screen.
  bool get canRefreshInlineAdsOnResume => !showingFullScreen && !justClosedFullScreen;

  /// An ad of ours closed a moment ago (the app "resumes" under it): not a real return from the background.
  bool get justClosedFullScreen => DateTime.now().difference(_lastFullScreen) < const Duration(seconds: 3);
  bool _skipNextAppOpen = false;
  bool _accessibilityReturnPending = false;
  bool _inForeground = true;

  RewardedAd? _rewarded;
  bool _loadingRewarded = false;
  bool _rewardedFailed = false;
  InterstitialAd? _interstitial;
  DateTime? _interstitialLoadedAt;
  Future<void>? _interstitialLoad;
  static const _interstitialTtl = Duration(minutes: 50);
  bool _loadingInterstitial = false;
  bool _interstitialFailed = false;
  AppOpenAd? _appOpen;
  DateTime? _appOpenLoadedAt;
  bool _loadingAppOpen = false;
  bool _appOpenFailed = false;

  /// A placement is on only when its `initialFlowAds` key is literally true (see remote_config.json).
  bool allowed(AdKey key) => canShow && RemoteConfigService.shouldShowAdForKey(key.key);

  static void _log(String msg) => debugPrint('[Ads] $msg');

  /// The placement will run in this session (config on, ads supported, not premium) — SDK readiness not required.
  bool willShow(AdKey key) =>
      supported && RemoteConfigService.shouldShowAdForKey(key.key) && !AppStateService.to.isPremium.value;

  bool _preload(AdKey key) => RemoteConfigService.shouldPreloadAdForKey(key.key);

  // ── Init ──────────────────────────────────────────────────────────────────
  Future<void>? _initFuture;

  /// The ONLY place the ad SDK starts (consent → MobileAds.initialize): called first thing on the splash
  /// (`SplashController.onReady`), never from main. Safe to call again (returns the same run).
  Future<void> init() => _initFuture ??= _init();

  bool _initDone = false;

  Future<void> _init() async {
    // Keep lifecycle tracking for Accessibility returns; navigation checks the app-open placement separately.
    WidgetsBinding.instance.addObserver(this);
    if (!supported) {
      _initDone = true;
      return;
    }
    try {
      await RemoteConfigService.readyFuture;
      await RemoteConfigService.initialFetchFuture;
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      ready.value = true;
      _log('SDK ready');
      // Only what `preloadAds` switches on is requested ahead of time.
      // Splash interstitial: requested on EVERY launch the moment the SDK is ready (not gated by `preloadAds`),
      // so it is ready when the splash ends. Only `initialFlowAds.int_spl_flow` (on/off) applies.
      if (RemoteConfigService.shouldShowAdForKey(AdKey.interstitialSplash.key)) _loadInterstitial();
    } catch (e) {
      debugPrint('AdService.init failed: $e');
    } finally {
      _initDone = true;
    }
  }

  // ── Ad funnel analytics ───────────────────────────────────────────────────
  /// Last AdMob load error code per placement (2 = network error), to tell "offline" from "no fill".
  final Map<AdKey, int> _lastLoadCode = {};

  /// Logs `BT_AD_NONET_*` / `BT_AD_NOFILL_*` when a waterfall ends with no ad (not when it was cancelled / not allowed).
  Future<T?> _funnel<T extends Ad>(AdKey key, String type, Future<T?> load) async {
    _lastLoadCode.remove(key);
    final ad = await load;
    if (ad == null && allowed(key) && unitIdsFor(key).isNotEmpty && _lastLoadCode.containsKey(key)) {
      final offline = _lastLoadCode[key] == 2;
      AnalyticsService.logEvent(
        offline ? AnalyticsEvents.adNoNetwork(key.key) : AnalyticsEvents.adNoFill(key.key),
        params: {'type': type, 'placement': key.key, 'code': _lastLoadCode[key]!},
      );
    }
    return ad;
  }

  void _adSkipped(AdKey key, String reason) =>
      AnalyticsService.logEvent(AnalyticsEvents.adSkipped(key.key), params: {'placement': key.key, 'reason': reason});

  void _adShowFailed(AdKey key, String type) =>
      AnalyticsService.logEvent(AnalyticsEvents.adShowFailed(key.key), params: {'type': type, 'placement': key.key});

  // ── Native (cached per SIZE/layout, shared by every placement of that layout) ───────────────────────────
  // Language/onboarding use their own planned preload only. Other slots share cached natives of the same layout.
  // Two kinds of background loads:
  //  * refillNative (scroll / tab warm-up): at most ONE ad per layout — skipped while any ad of that layout is cached or loading.
  //  * preloadNative (a planned screen, e.g. onboarding page 1 → 2 → 3, all the same layout): ONE ad PER PLACEMENT — a
  //    planned placement is skipped only if that same placement already has an ad cached or loading.
  final Map<NativeStyle, List<({NativeAd ad, DateTime at, AdKey key})>> _nativePool = {};
  final Map<NativeStyle, List<({AdKey key, Future<void> done})>> _nativeLoading = {};
  final Map<NativeStyle, int> _nativeDisplayLoading = {};

  // First-run pages must not consume a later page's preload just because its layout matches.
  static const _pageNativePlacements = {
    AdKey.nativeLanguage,
    AdKey.nativeLanguagePicked,
    AdKey.nativeLanguageEnglish,
    AdKey.nativeLanguageEnglishPicked,
    AdKey.nativeOb1,
    AdKey.nativeOb2,
    AdKey.nativeOb3,
  };

  /// AdMob native ads expire after about an hour; older cached ones are dropped instead of shown.
  static const _nativeTtl = Duration(minutes: 50);

  void _clearNativePool() {
    for (final list in _nativePool.values) {
      for (final e in list) {
        e.ad.dispose();
      }
    }
    _nativePool.clear();
  }

  bool _hasCachedNative(NativeStyle style) {
    final list = _nativePool[style];
    if (list == null) return false;
    final now = DateTime.now();
    list.removeWhere((e) {
      final stale = now.difference(e.at) > _nativeTtl;
      if (stale) e.ad.dispose();
      return stale;
    });
    return list.isNotEmpty;
  }

  NativeAd _buildNative(AdKey key, String unitId, NativeAdListener listener) {
    final factoryId = key.nativeStyle.factoryId;
    if (factoryId != null) {
      // Reference-style Android layout (res/layout/native_ad_*.xml).
      return NativeAd(
        adUnitId: unitId,
        factoryId: factoryId,
        customOptions: key.nativeStyle == NativeStyle.collapsible ? {'collapsibleId': UniqueKey().toString()} : null,
        request: const AdRequest(),
        listener: listener,
      );
    }
    return NativeAd(
      adUnitId: unitId,
      request: const AdRequest(),
      listener: listener,
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.medium,
        mainBackgroundColor: AppColors.white,
        cornerRadius: 14,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: AppColors.white,
          backgroundColor: AppColors.secondary,
          size: 16,
        ),
        primaryTextStyle: NativeTemplateTextStyle(textColor: AppColors.textPrimary, size: 15),
        secondaryTextStyle: NativeTemplateTextStyle(textColor: AppColors.textSecondary, size: 13),
      ),
    );
  }

  Future<bool> collapseNative(NativeAd ad) async {
    final id = ad.customOptions?['collapsibleId'];
    return id is String ? OverlayService.collapseNativeAd(id) : false;
  }

  /// Loads a native ahead of time when `preloadAds` has it on. A later [takeNative] gets it instantly.
  /// Skipped only when this placement already has its planned ad cached or loading.
  Future<void> preloadNative(AdKey key) {
    if (key == AdKey.nativeExit) return Future.value(); // Exit is cache-only.
    // Not `allowed()`: that needs the SDK ready. A preload requested earlier (e.g. Language opening while consent /
    // SDK start is still running) waits for the SDK inside _loadNative instead of being dropped.
    if (!willShow(key) || !_preload(key)) return Future.value();
    return _startNativeLoad(key, 'preload');
  }

  /// Loads the NEXT native of [key]'s layout into the pool even when `preloadAds` is off. Used right after a tab's
  /// ad was shown, so coming back to the tab shows it instantly. A visible slot that asks meanwhile waits for it.
  Future<void> refillNative(AdKey key) {
    if (key == AdKey.nativeExit) return Future.value();
    if (!willShow(key)) return Future.value();
    // A visible slot is already requesting this layout. Do not start a second
    // background request just because the user begins scrolling meanwhile.
    if ((_nativeDisplayLoading[key.nativeStyle] ?? 0) > 0) return Future.value();
    return _startNativeLoad(key, 'refill');
  }

  Future<void> _startNativeLoad(AdKey key, String why) {
    final style = key.nativeStyle;
    final running = _nativeLoading[style] ?? const [];
    if (why == 'preload') {
      // A planned placement needs its OWN ad: only skip when this same placement already has one cached or loading.
      _hasCachedNative(style); // drops expired entries first
      if ((_nativePool[style] ?? const []).any((e) => e.key == key)) return Future.value();
      for (final r in running) {
        if (r.key == key) return r.done;
      }
    } else {
      // Warm-up: one ad per layout is enough.
      if (_hasCachedNative(style)) return Future.value();
      if (running.isNotEmpty) return running.first.done;
    }
    _log('$why ${key.key}');
    final done = _loadNative(key);
    (_nativeLoading[style] ??= []).add((key: key, done: done));
    return done;
  }

  Future<void> _loadNative(AdKey key) async {
    try {
      await _waitReady();
      final cancellation = _loadCancellation;
      final ad = await _loadNativeWithPriority(key);
      if (ad != null) {
        if (!cancellation.isCancelled && allowed(key)) {
          (_nativePool[key.nativeStyle] ??= []).add((ad: ad, at: DateTime.now(), key: key));
          _log('cached ${key.key} (${key.nativeStyle.name})');
        } else {
          ad.dispose();
        }
      }
    } finally {
      final list = _nativeLoading[key.nativeStyle];
      list?.removeWhere((e) => e.key == key);
      if (list != null && list.isEmpty) _nativeLoading.remove(key.nativeStyle);
    }
  }

  Future<void> _waitReady() async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!ready.value && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  /// First-run Language/onboarding take their own cached ad; other slots may share a matching layout.
  /// Removed from the pool because an ad can sit in only one AdWidget.
  NativeAd? takeNative(AdKey key) {
    final style = key.nativeStyle;
    if (!_hasCachedNative(style)) return null;
    final list = _nativePool[style]!;
    // The ad preloaded for THIS placement first, otherwise the oldest of the layout.
    final own = list.indexWhere((e) => e.key == key);
    if (own < 0 && _pageNativePlacements.contains(key)) return null;
    return list.removeAt(own >= 0 ? own : 0).ad;
  }

  /// Decide Exit's content before opening. Only unused, fixed-height native layouts are eligible;
  /// first-run page reservations and full-screen ads cannot be borrowed by this sheet.
  ({NativeAd ad, NativeStyle style})? takeCachedNativeForExit() {
    if (!isSupported || !willShow(AdKey.nativeExit)) return null;
    final preferred = AdKey.nativeExit.nativeStyle;
    for (final style in [preferred, ...NativeStyle.values.where((style) => style != preferred && style.height > 0)]) {
      if (!_hasCachedNative(style)) continue;
      final list = _nativePool[style]!;
      final index = list.indexWhere((entry) => !_pageNativePlacements.contains(entry.key));
      if (index >= 0) return (ad: list.removeAt(index).ad, style: style);
    }
    return null;
  }

  /// Shows a cached native of this layout if there is one; else waits for the in-flight load of this layout; else
  /// loads. Returns null when the placement is off or nothing could be loaded.
  Future<NativeAd?> loadNative(AdKey key) async {
    // Config / premium only here: a slot that becomes visible before the SDK is ready (the splash native)
    // must wait for it below, not collapse.
    if (!willShow(key)) {
      return null;
    }
    if (key == AdKey.nativeExit) return takeNative(key); // Never request or wait on Exit.
    final cached = takeNative(key);
    if (cached != null) {
      _log('show ${key.key} (from ${key.nativeStyle.name} cache)');
      return cached;
    }
    final running = _nativeLoading[key.nativeStyle] ?? const [];
    // First-run pages wait only for their own preload; other slots may join a matching layout's load.
    final inflight =
        running.where((e) => e.key == key).firstOrNull ??
        (_pageNativePlacements.contains(key) ? null : running.firstOrNull);
    if (inflight != null) {
      _log('show ${key.key} (waiting for the ${key.nativeStyle.name} load)');
      await inflight.done;
      final loaded = takeNative(key);
      // A failed load for THIS placement is not retried at once (one request per attempt); another placement's is.
      if (loaded != null || inflight.key == key) return loaded;
    }
    _log('show ${key.key} (nothing cached, loading now)');
    final style = key.nativeStyle;
    _nativeDisplayLoading[style] = (_nativeDisplayLoading[style] ?? 0) + 1;
    try {
      await _waitReady();
      return await _loadNativeWithPriority(key);
    } finally {
      final remaining = (_nativeDisplayLoading[style] ?? 1) - 1;
      if (remaining == 0) {
        _nativeDisplayLoading.remove(style);
      } else {
        _nativeDisplayLoading[style] = remaining;
      }
    }
  }

  Future<NativeAd?> _loadNativeWithPriority(AdKey key) => _funnel(key, 'native', _loadNativeWaterfall(key));

  Future<NativeAd?> _loadNativeWaterfall(AdKey key) {
    final cancellation = _loadCancellation;
    return loadAdWaterfall(
      ids: unitIdsFor(key),
      isAllowed: () => !cancellation.isCancelled && allowed(key),
      discard: (ad) => ad.dispose(),
      load: (id, timeout) {
        NativeAd? pending;
        return requestAd<NativeAd>(
          timeout: timeout,
          cancellation: cancellation,
          dispose: (ad) => ad.dispose(),
          abandon: () => pending?.dispose(),
          start: (loaded, failed) {
            _log('${key.key} request unit=$id');
            pending = _buildNative(
              key,
              id,
              NativeAdListener(
                onAdLoaded: (ad) => loaded(ad as NativeAd),
                onPaidEvent: _paidEvent('native', key, id),
                onAdFailedToLoad: (_, error) {
                  _log('${key.key} failed unit=$id: ${error.message}');
                  _lastLoadCode[key] = error.code;
                  failed();
                },
              ),
            );
            return pending!.load();
          },
        );
      },
    );
  }

  /// AdMob paid (impression revenue) callback → Facebook `AdImpression` (VND-converted) + Adjust ad revenue.
  /// Same call sites/shape as nutrition_tracker; every format (native, banner, interstitial, rewarded, app-open).
  OnPaidEventCallback _paidEvent(String adType, AdKey key, String unitId) => (ad, valueMicros, precision, currency) {
    _log('${key.key} paid $adType value=${valueMicros / 1000000.0} $currency precision=${precision.name}');
    unawaited(
      FacebookEventsService.logAdImpression(
        adType: adType,
        placement: key.key,
        currencyCode: currency,
        valueMicros: valueMicros,
        precision: precision,
        adUnitId: unitId,
        adPlatform: ad.responseInfo?.mediationAdapterClassName ?? 'Admob',
      ),
    );
    unawaited(AdjustEventsService.logAdImpression(valueMicros: valueMicros, currencyCode: currency));
  };

  /// Shared placement lookup for native, banner and full-screen ad loaders.
  List<String> unitIdsFor(AdKey key) => AdIds.forPlacement(key);

  Future<T?> _loadFullScreenWithPriority<T extends Ad>(
    AdKey key,
    Future<void> Function(String id, void Function(T) loaded, void Function(LoadAdError) failed) start, {
    Duration timeout = const Duration(seconds: 15),
  }) => _funnel<T>(
    key,
    T.toString().replaceAll('Ad', '').toLowerCase(),
    _loadFullScreenWaterfall<T>(key, start, timeout: timeout),
  );

  Future<T?> _loadFullScreenWaterfall<T extends Ad>(
    AdKey key,
    Future<void> Function(String id, void Function(T) loaded, void Function(LoadAdError) failed) start, {
    Duration timeout = const Duration(seconds: 15),
  }) {
    final cancellation = _loadCancellation;
    return loadAdWaterfall(
      ids: unitIdsFor(key),
      isAllowed: () => !cancellation.isCancelled && allowed(key),
      discard: (ad) => ad.dispose(),
      timeout: timeout,
      load: (id, wait) => requestAd<T>(
        timeout: wait,
        cancellation: cancellation,
        dispose: (ad) => ad.dispose(),
        start: (loaded, failed) {
          _log('${key.key} request unit=$id');
          return start(id, loaded, (error) {
            _log('${key.key} failed unit=$id: ${error.message}');
            _lastLoadCode[key] = error.code;
            failed();
          });
        },
      ),
    );
  }

  Future<BannerAd?> loadBanner(AdKey key) => _funnel(key, 'banner', _loadBannerWaterfall(key));

  Future<BannerAd?> _loadBannerWaterfall(AdKey key) {
    final cancellation = _loadCancellation;
    return loadAdWaterfall(
      ids: unitIdsFor(key),
      isAllowed: () => !cancellation.isCancelled && allowed(key),
      discard: (ad) => ad.dispose(),
      load: (id, timeout) {
        BannerAd? pending;
        return requestAd<BannerAd>(
          timeout: timeout,
          cancellation: cancellation,
          dispose: (ad) => ad.dispose(),
          abandon: () => pending?.dispose(),
          start: (loaded, failed) {
            _log('${key.key} request unit=$id');
            pending = BannerAd(
              adUnitId: id,
              size: AdSize.banner,
              request: const AdRequest(extras: {'collapsible': 'bottom'}),
              listener: BannerAdListener(
                onAdLoaded: (ad) => loaded(ad as BannerAd),
                onPaidEvent: _paidEvent('banner', key, id),
                onAdFailedToLoad: (_, error) {
                  _log('${key.key} failed unit=$id: ${error.message}');
                  _lastLoadCode[key] = error.code;
                  failed();
                },
              ),
            );
            return pending!.load();
          },
        );
      },
    );
  }

  /// Set true ONLY while testing the consent form on our own phone (India never needs it otherwise): forces the
  /// EEA geography for the device IDs below. Never ship true.
  static const bool _debugForceEeaConsent = false;

  /// Hashed device ID printed by the UMP SDK in logcat the first time it runs on a phone
  /// ("Use new ConsentDebugSettings.Builder().addTestDeviceHashedId(...)"). Only used with [_debugForceEeaConsent].
  static const List<String> _debugTestDeviceIds = <String>[];

  /// Google UMP (certified IAB TCF CMP) consent, same flow as nutrition_tracker: ask Google whether THIS user needs
  /// a decision (EEA/UK/Switzerland, regulated US states), then show the form published in AdMob
  /// (Privacy & messaging) if required. No timeout: the user may take as long as they need on the form; outside
  /// regulated regions this resolves at once. The form only appears once the GDPR message is published in AdMob.
  Future<void> _gatherConsent() async {
    final params = ConsentRequestParameters(
      consentDebugSettings: _debugForceEeaConsent
          ? ConsentDebugSettings(debugGeography: DebugGeography.debugGeographyEea, testIdentifiers: _debugTestDeviceIds)
          : null,
    );
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
            if (error != null) _log('consent form error (${error.errorCode}): ${error.message}');
          });
        } catch (e) {
          _log('consent form failed: $e');
        } finally {
          if (!done.isCompleted) done.complete();
        }
      },
      (FormError error) {
        _log('consent info update failed (${error.errorCode}): ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future;
  }

  /// Settings shows "Ad Privacy Options" only when Google says the user must be able to change their choice.
  static Future<bool> isPrivacyOptionsRequired() async {
    if (!Platform.isAndroid) return false;
    try {
      final status = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (e) {
      _log('privacy options status failed: $e');
      return false;
    }
  }

  /// Re-opens the consent form so the user can change an earlier choice (Settings row).
  static Future<void> showPrivacyOptionsForm() async {
    if (!Platform.isAndroid) return;
    try {
      await ConsentForm.showPrivacyOptionsForm((FormError? error) {
        if (error != null) _log('privacy options form error (${error.errorCode}): ${error.message}');
      });
    } catch (e) {
      _log('privacy options form failed: $e');
    }
  }

  @override
  void onClose() {
    RemoteConfigService.revision.removeListener(_onConfigChanged);
    _loadCancellation.cancel();
    _clearNativePool();
    WidgetsBinding.instance.removeObserver(this);
    _rewarded?.dispose();
    _interstitial?.dispose();
    _appOpen?.dispose();
    super.onClose();
  }

  /// Skip one return from an external experience such as the native review prompt.
  void skipNextAppOpen() => _skipNextAppOpen = true;

  /// Accessibility returns show app-open too, after permission/guide handoff has finished.
  void expectAccessibilityReturn() => _accessibilityReturnPending = true;

  // ── Rewarded ──────────────────────────────────────────────────────────────
  Future<void> _loadRewarded() async {
    if (!allowed(AdKey.rewardedUnlock) || _rewarded != null || _loadingRewarded || _rewardedFailed) return;
    _loadingRewarded = true;
    final cancellation = _loadCancellation;
    final ad = await _loadFullScreenWithPriority<RewardedAd>(
      AdKey.rewardedUnlock,
      (id, loaded, failed) => RewardedAd.load(
        adUnitId: id,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) => loaded(ad..onPaidEvent = _paidEvent('rewarded', AdKey.rewardedUnlock, id)),
          onAdFailedToLoad: failed,
        ),
      ),
      timeout: const Duration(seconds: 6),
    );
    if (cancellation.isCancelled) ad?.dispose();
    _rewarded = cancellation.isCancelled ? null : ad;
    _rewardedFailed = _rewarded == null;
    _loadingRewarded = false;
  }

  /// Shows a rewarded ad (waits up to [wait] for one to load). See [AdOutcome].
  Future<AdOutcome> showRewarded({Duration wait = const Duration(seconds: 6)}) async {
    if (!allowed(AdKey.rewardedUnlock) || showingFullScreen) return AdOutcome.unavailable;
    _loadingFullScreen = true;
    if (!_loadingRewarded) _rewardedFailed = false;
    RewardedAd? loaded;
    try {
      return await runWithAdLoadingDialog(() async {
        final deadline = DateTime.now().add(wait);
        while (_rewarded == null &&
            !_rewardedFailed &&
            allowed(AdKey.rewardedUnlock) &&
            DateTime.now().isBefore(deadline)) {
          _loadRewarded();
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
        final ad = _rewarded;
        if (ad == null || !allowed(AdKey.rewardedUnlock)) return AdOutcome.unavailable;
        loaded = ad;
        _rewarded = null;

        final result = Completer<AdOutcome>();
        var earned = false;
        _showing = true;
        ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
          onAdDismissedFullScreenContent: (ad) {
            ad.dispose();
            if (!result.isCompleted) result.complete(earned ? AdOutcome.earned : AdOutcome.dismissed);
          },
          onAdFailedToShowFullScreenContent: (ad, e) {
            _adShowFailed(AdKey.rewardedUnlock, 'rewarded');
            ad.dispose();
            if (!result.isCompleted) result.complete(AdOutcome.unavailable);
          },
        );
        await _presentFullScreen(
          ad,
          () => ad.show(onUserEarnedReward: (_, _) => earned = true),
          result.future,
          immersive: true,
        );
        final outcome = await result.future;
        AnalyticsService.logEvent(switch (outcome) {
          AdOutcome.earned => AnalyticsEvents.adRewardEarned,
          AdOutcome.dismissed => AnalyticsEvents.adRewardDismissed,
          AdOutcome.unavailable => AnalyticsEvents.adRewardNoFill,
        });
        return outcome;
      });
    } catch (error) {
      loaded?.dispose();
      _log('rewarded presentation failed: $error');
      return AdOutcome.unavailable;
    } finally {
      _loadingFullScreen = false;
    }
  }

  // ── Interstitial (capped) ─────────────────────────────────────────────────
  Future<void> _loadInterstitial() =>
      _interstitialLoad ??= _loadSplashInterstitial().whenComplete(() => _interstitialLoad = null);

  InterstitialAd? _takeCachedInterstitial() {
    final ad = _interstitial;
    final loadedAt = _interstitialLoadedAt;
    _interstitial = null;
    _interstitialLoadedAt = null;
    if (ad != null && (loadedAt == null || DateTime.now().difference(loadedAt) >= _interstitialTtl)) {
      ad.dispose();
      return null;
    }
    return ad;
  }

  Future<void> _loadSplashInterstitial() async {
    if (!canShow || _interstitial != null || _loadingInterstitial) return;
    _loadingInterstitial = true;
    _interstitialFailed = false;
    final cancellation = _loadCancellation;
    final ad = await _loadFullScreenWithPriority<InterstitialAd>(
      AdKey.interstitialSplash,
      (id, loaded, failed) => InterstitialAd.load(
        adUnitId: id,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) => loaded(ad..onPaidEvent = _paidEvent('interstitial', AdKey.interstitialSplash, id)),
          onAdFailedToLoad: failed,
        ),
      ),
      timeout: Duration(seconds: RemoteConfigService.getInterstitialWaitSeconds()),
    );
    if (cancellation.isCancelled) ad?.dispose();
    _interstitial = cancellation.isCancelled ? null : ad;
    _interstitialLoadedAt = _interstitial == null ? null : DateTime.now();
    _interstitialFailed = _interstitial == null;
    _loadingInterstitial = false;
  }

  // ── Count-wise interstitials (no preload) ─────────────────────────────────
  final Map<AdKey, int> _triggerCounts = {};
  bool _hasTappedViewMoreBattery = false;

  /// Home and View More share int_battery's session counter. The first View More tap
  /// advances that counter but never shows an ad, even when its count would be due.
  Future<void> showBatteryTapInterstitial(BatteryTapSource source) async {
    const key = AdKey.interstitialBattery;
    if (source == BatteryTapSource.viewMore && !_hasTappedViewMoreBattery) {
      _hasTappedViewMoreBattery = true;
      if (allowed(key) && !showingFullScreen) _countDue(key, CountMode.firstThenEveryNth);
      _adSkipped(key, 'first_viewmore_battery_tap');
      return;
    }
    await showCountedInterstitial(key, mode: CountMode.firstThenEveryNth);
  }

  /// `<key>_count` gate (Meowdoku / nutrition_tracker): 1 (or missing) = every trigger, N = every N-th trigger.
  bool _countDue(AdKey key, CountMode mode) {
    final next = (_triggerCounts[key] ?? 0) + 1;
    _triggerCounts[key] = next;
    if (mode == CountMode.secondOnly) {
      _log('${key.key}: tap $next (${next == 2 ? 'due' : 'skipped'}, 2nd only)');
      return next == 2;
    }
    final count = RemoteConfigService.getAdsFlowCountForKey(key.key);
    final due = switch (mode) {
      _ when count <= 1 => true,
      CountMode.firstThenEveryNth => (next - 1) % count == 0,
      _ => next % count == 0,
    };
    _log('${key.key}: count $next/$count ${due ? 'due' : 'skipped'}');
    return due;
  }

  /// Tap-triggered interstitial: when the placement is on and the count gate is due, consumes a cached ad first (or
  /// waits for the current splash preload). Only an empty cache starts a request for this placement (a small
  /// "Loading ad…" card meanwhile; the new request has an 8 s budget), shows it and completes when it closes — callers `await` it before
  /// navigating / opening the sheet. Never blocks when there is no ad.
  Future<void> showCountedInterstitial(AdKey key, {CountMode mode = CountMode.everyNth}) async {
    if (!allowed(key)) return;
    if (showingFullScreen) {
      _adSkipped(key, 'full_screen_ad_showing');
      return;
    }
    if (!_countDue(key, mode)) {
      _adSkipped(key, 'count_gate');
      return;
    }
    await _showInterstitial(key);
  }

  /// Requested only on an unpurchased subscription close, with no counter or preload.
  Future<void> showSubscriptionCloseInterstitial() => _showInterstitial(AdKey.interstitialSubscriptionClose);

  Future<void> _showInterstitial(AdKey key) async {
    if (!allowed(key) || showingFullScreen) return;
    _loadingFullScreen = true;
    InterstitialAd? loaded;
    try {
      await runWithAdLoadingDialog(() async {
        // A splash request can still be finishing after navigation. Reuse it rather than loading in parallel.
        await _interstitialLoad;
        if (!allowed(key)) return;
        final cached = _takeCachedInterstitial();
        final ad = cached ?? await _loadInterstitialNow(key);
        if (cached != null) _log('${key.key}: using cached splash interstitial');
        loaded = ad;
        if (ad == null || _showing || !allowed(key)) {
          ad?.dispose();
          return;
        }
        _log('show ${key.key}');
        AnalyticsService.logEvent(AnalyticsEvents.adShown(key.key));
        final closed = Completer<void>();
        _showing = true;
        ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
          onAdDismissedFullScreenContent: (ad) {
            ad.dispose();
            if (!closed.isCompleted) closed.complete();
          },
          onAdFailedToShowFullScreenContent: (ad, e) {
            _adShowFailed(key, 'interstitial');
            ad.dispose();
            if (!closed.isCompleted) closed.complete();
          },
        );
        await _presentFullScreen(ad, ad.show, closed.future, immersive: true);
      });
    } catch (error) {
      loaded?.dispose();
      _log('${key.key} presentation failed: $error');
    } finally {
      _loadingFullScreen = false;
    }
  }

  Future<InterstitialAd?> _loadInterstitialNow(AdKey key) => _loadFullScreenWithPriority<InterstitialAd>(
    key,
    (id, loaded, failed) => InterstitialAd.load(
      adUnitId: id,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => loaded(ad..onPaidEvent = _paidEvent('interstitial', key, id)),
        onAdFailedToLoad: failed,
      ),
    ),
    timeout: const Duration(seconds: 8),
  );

  /// After the splash: waits up to `int_spl_wait` seconds (config, default 10) for the SDK and the preloaded
  /// interstitial, shows it and completes when it is closed. Completes quietly when it is off or unavailable.
  Future<void> showSplashInterstitial() async {
    if (!isSupported || !RemoteConfigService.shouldShowAdForKey(AdKey.interstitialSplash.key)) return;
    final deadline = DateTime.now().add(Duration(seconds: RemoteConfigService.getInterstitialWaitSeconds()));
    while ((!ready.value || _interstitial == null) && DateTime.now().isBefore(deadline)) {
      // SDK never came up (no consent / init error) → don't hold the splash.
      if (_initDone && !ready.value) return;
      if (ready.value && !_loadingInterstitial) {
        // The request already failed → move on instead of retrying on the splash.
        if (_interstitialFailed) return;
        _loadInterstitial();
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!allowed(AdKey.interstitialSplash) || _interstitial == null || _showing) {
      _log('splash interstitial skipped (ready=${ready.value}, loaded=${_interstitial != null})');
      return;
    }
    final ad = _takeCachedInterstitial();
    if (ad == null) return;
    _log('show int_spl_flow');
    AnalyticsService.logEvent(AnalyticsEvents.adShown('int_spl_flow'));
    final closed = Completer<void>();
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        _log('int_spl_flow failed to show: ${e.message}');
        _adShowFailed(AdKey.interstitialSplash, 'interstitial');
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
      },
    );
    await _presentFullScreen(ad, ad.show, closed.future, immersive: true);
  }

  // ── App open ──────────────────────────────────────────────────────────────
  Future<void> _loadAppOpen() async {
    if (!allowed(AdKey.appOpen) || _loadingAppOpen || _appOpenFailed) return;
    final fresh = _appOpen != null && DateTime.now().difference(_appOpenLoadedAt!) < _appOpenExpiry;
    if (fresh) return;
    _appOpen?.dispose();
    _appOpen = null;
    _loadingAppOpen = true;
    final cancellation = _loadCancellation;
    final ad = await _loadFullScreenWithPriority<AppOpenAd>(
      AdKey.appOpen,
      (id, loaded, failed) => AppOpenAd.load(
        adUnitId: id,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) => loaded(ad..onPaidEvent = _paidEvent('app_open', AdKey.appOpen, id)),
          onAdFailedToLoad: failed,
        ),
      ),
      timeout: const Duration(seconds: 5),
    );
    if (cancellation.isCancelled) ad?.dispose();
    _appOpen = cancellation.isCancelled ? null : ad;
    _appOpenFailed = _appOpen == null;
    if (_appOpen != null) _appOpenLoadedAt = DateTime.now();
    _loadingAppOpen = false;
  }

  Future<void> _showAppOpen() async {
    final ad = _appOpen;
    if (ad == null || _showing) {
      _log('app-open not shown (loaded=${ad != null}, showing=$_showing)');
      return;
    }
    _log('show open_ad');
    AnalyticsService.logEvent(AnalyticsEvents.adShown('open_ad'));
    _appOpen = null;
    final closed = Completer<void>();
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback<AppOpenAd>(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
      },
    );
    await _presentFullScreen(ad, ad.show, closed.future);
  }

  /// Called by the Welcome Back screen: shows the app-open ad when that placement is on (loads it first, waiting
  /// at most [wait]); completes when closed or when there is nothing to show.
  Future<void> showAppOpenOnReturn({Duration wait = const Duration(seconds: 5)}) async {
    if (!allowed(AdKey.appOpen) || showingFullScreen) return;
    final gap = Duration(seconds: RemoteConfigService.getAppOpenGapSeconds());
    if (DateTime.now().difference(_lastFullScreen) < gap) {
      _log('app-open skipped (a full-screen ad closed < ${gap.inSeconds} s ago)');
      return;
    }
    _loadingFullScreen = true;
    if (!_loadingAppOpen) _appOpenFailed = false;
    try {
      _log('app-open on return (ready=${_appOpen != null})');
      final deadline = DateTime.now().add(wait);
      while (_appOpen == null && !_appOpenFailed && allowed(AdKey.appOpen) && DateTime.now().isBefore(deadline)) {
        _loadAppOpen();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      await _showAppOpen();
    } catch (error) {
      _log('app-open presentation failed: $error');
    } finally {
      _loadingFullScreen = false;
    }
  }

  // ── Lifecycle: app-open on coming back from the background ────────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _inForeground = false;
      _pausedAt ??= DateTime.now();
      _pausedForAd = _pausedForAd || showingFullScreen;
    } else if (state == AppLifecycleState.resumed) {
      _inForeground = true;
      final wasPaused = _pausedAt != null;
      final away = _pausedAt == null ? Duration.zero : DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
      final returningFromAd = _pausedForAd;
      _pausedForAd = false;
      if (wasPaused && _accessibilityReturnPending && !returningFromAd && !showingFullScreen) {
        _accessibilityReturnPending = false;
        _skipNextAppOpen = false;
        unawaited(_welcomeAfterAccessibility());
        return;
      }
      if (_skipNextAppOpen) {
        _skipNextAppOpen = false;
        return;
      }
      final minAway = Duration(seconds: RemoteConfigService.getAppOpenAwaySeconds());
      if (!wasPaused || returningFromAd || showingFullScreen || away < minAway) {
        _log('resume: no welcome (away ${away.inSeconds}s < ${minAway.inSeconds}s or ad showing)');
        return;
      }
      // Coming back to the app (any screen after first-run): "Welcome back" screen; it shows the app-open ad
      // (when allowed) and closes itself.
      _showWelcomeBack();
    }
  }

  Future<void> _welcomeAfterAccessibility() async {
    // Let the grant close How to Enable and unblock its awaiting Apply before covering it with Welcome Back.
    if (Get.isRegistered<AppStateService>()) await AppStateService.to.refreshPermission();
    await WidgetsBinding.instance.endOfFrame;
    if (_inForeground && !showingFullScreen) _showWelcomeBack();
  }

  void _showWelcomeBack() {
    // Welcome Back is the app-open loading screen, so it follows the same
    // platform, premium and placement gates as that ad.
    if (!willShow(AdKey.appOpen)) return;
    final route = Get.currentRoute;
    const firstRun = {Routes.splash, Routes.language, Routes.onboarding, Routes.welcomeBack};
    if (firstRun.contains(route)) {
      _log('resume: no welcome on $route');
      return;
    }
    _log('resume: welcome back (route $route)');
    Get.toNamed(Routes.welcomeBack);
  }

  /// Accessibility windows sit above AdMob's Activity: hide them before presenting any full-screen ad.
  /// Restore visibility on dismissal, failed presentation, or a platform exception without changing saved settings.
  Future<void> _presentFullScreen(
    AdWithoutView ad,
    Future<void> Function() show,
    Future<void> closed, {
    bool immersive = true,
  }) async {
    try {
      await presentFullScreenAd(
        show: () async {
          // Configure the SDK's own Activity too, not only the Flutter host's system bars.
          await ad.setImmersiveMode(immersive);
          await show();
        },
        closed: closed,
        immersive: immersive,
      );
    } catch (_) {
      await ad.dispose();
      rethrow;
    } finally {
      _afterFullScreen();
    }
  }

  void _afterFullScreen() {
    _showing = false;
    _lastFullScreen = DateTime.now();
    // The paused/resumed pair records whether an ad caused it, independent of callback ordering.
  }
}
