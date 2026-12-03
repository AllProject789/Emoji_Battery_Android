import 'ad_keys.dart';
import 'services/ad_waterfall.dart';
import 'services/remote_config_service.dart';

/// AdMob ids. While [isTestMode] is true ONLY Google's public TEST ids are used.
/// Before release: create three units per placement and fill [realByPlacement],
/// put the real APP id in `android/app/src/main/AndroidManifest.xml` (meta-data `com.google.android.gms.ads.APPLICATION_ID`)
/// and flip [isTestMode] to false.
class AdIds {
  AdIds._();

  /// true uses Google's public test IDs; false uses the configured live placement IDs.
  static const isTestMode = true;

  // ── Google test ids (Android) ─────────────────────────────────────────────
  static const _testBanner = 'ca-app-pub-3940256099942544/9214589741'; // adaptive banner
  static const _testNative = 'ca-app-pub-3940256099942544/2247696110';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const _testAppOpen = 'ca-app-pub-3940256099942544/9257395921';

  /// Each list is [_hi1, _hi2, _all], before remote priority ordering.
  /// Empty entries are deliberately skipped until this app's IDs are supplied.
  /// Source: live Emoji Battery Customize sheet, ADs (1.6) + ADs (1.1), verified 2026-12-01.
  /// Missing sheet IDs stay blank except for the documented temporary shared units below.
  static const Map<AdKey, List<String>> realByPlacement = {
    // ADs 1.7: dedicated units pending from the owner. Never borrow another placement's IDs.
    AdKey.nativeLanguageEnglish: ['', '', ''],
    AdKey.nativeLanguageEnglishPicked: ['', '', ''],
    AdKey.interstitialBattery: ['', '', ''],
    AdKey.interstitialSubscriptionClose: ['', '', ''],
    AdKey.nativeSplash: ['', 'ca-app-pub-1168261283036318/5113015749', 'ca-app-pub-1168261283036318/2418430027'],
    AdKey.interstitialSplash: ['', 'ca-app-pub-1168261283036318/2206565660', 'ca-app-pub-1168261283036318/7163686367'],
    AdKey.nativeLanguage: ['', 'ca-app-pub-1168261283036318/8284819047', 'ca-app-pub-1168261283036318/9642313922'],
    AdKey.nativeLanguagePicked: [
      '',
      'ca-app-pub-1168261283036318/8860689069',
      'ca-app-pub-1168261283036318/7149505812',
    ],
    AdKey.nativeOb1: ['', 'ca-app-pub-1168261283036318/2020909003', 'ca-app-pub-1168261283036318/1220898424'],
    AdKey.nativeOb2: ['', 'ca-app-pub-1168261283036318/9618082012', 'ca-app-pub-1168261283036318/9969616984'],
    AdKey.nativeObFull: ['', 'ca-app-pub-1168261283036318/8797040072', 'ca-app-pub-1168261283036318/8462587489'],
    AdKey.nativeOb3: ['', 'ca-app-pub-1168261283036318/4860579355', 'ca-app-pub-1168261283036318/3539940007'],
    AdKey.nativeHome: ['', 'ca-app-pub-1168261283036318/7081663998', 'ca-app-pub-1168261283036318/7594735080'],
    AdKey.nativePermission: ['', 'ca-app-pub-1168261283036318/3659178326', 'ca-app-pub-1168261283036318/6030371972'],
    AdKey.nativeUnlock: ['', 'ca-app-pub-1168261283036318/7051628421', 'ca-app-pub-1168261283036318/6022845148'],
    AdKey.nativeHideApps: ['', 'ca-app-pub-1168261283036318/6860056731', 'ca-app-pub-1168261283036318/4717290304'],
    AdKey.nativeEditor: ['', 'ca-app-pub-1168261283036318/2920811728', 'ca-app-pub-1168261283036318/4968571742'],
    AdKey.nativeStatusBar: ['', 'ca-app-pub-1168261283036318/1164876927', 'ca-app-pub-1168261283036318/7946088877'],
    AdKey.nativeIcon: ['', 'ca-app-pub-1168261283036318/1336267319', 'ca-app-pub-1168261283036318/5319925539'],
    AdKey.nativeCustomize: ['', 'ca-app-pub-1168261283036318/8602629222', 'ca-app-pub-1168261283036318/6006321248'],
    AdKey.nativeSetting: ['', 'ca-app-pub-1168261283036318/5276667270', 'ca-app-pub-1168261283036318/3655490079'],
    AdKey.nativeGesture: ['', 'ca-app-pub-1168261283036318/9781733549', 'ca-app-pub-1168261283036318/3411947497'],
    AdKey.nativePet: ['', 'ca-app-pub-1168261283036318/4533276291', 'ca-app-pub-1168261283036318/2342408408'],
    AdKey.nativeAnimation: ['', 'ca-app-pub-1168261283036318/6906404172', 'ca-app-pub-1168261283036318/1029326736'],
    AdKey.nativeSticker: ['', 'ca-app-pub-1168261283036318/2154524967', 'ca-app-pub-1168261283036318/9586473602'],
    AdKey.nativeStickerExpanded: [
      'ca-app-pub-1168261283036318/2518971566',
      'ca-app-pub-1168261283036318/4023624920',
      'ca-app-pub-1168261283036318/7879109454',
    ],
    AdKey.nativeStickerLib: ['', 'ca-app-pub-1168261283036318/3897097453', 'ca-app-pub-1168261283036318/5972155515'],
    AdKey.nativeViewMore: ['', 'ca-app-pub-1168261283036318/6397022303', 'ca-app-pub-1168261283036318/3021065255'],
    AdKey.nativePetLib: ['', 'ca-app-pub-1168261283036318/3580442225', 'ca-app-pub-1168261283036318/9434626484'],
    AdKey.nativeIsland: ['', 'ca-app-pub-1168261283036318/4728787223', 'ca-app-pub-1168261283036318/8121544810'],
    AdKey.nativeIslandSheet: ['', 'ca-app-pub-1168261283036318/3799296040', 'ca-app-pub-1168261283036318/4868695511'],
    AdKey.nativeBackgrounds: ['', 'ca-app-pub-1168261283036318/7546969369', 'ca-app-pub-1168261283036318/1067770044'],
    AdKey.nativeTroll: ['', 'ca-app-pub-1168261283036318/7355397673', 'ca-app-pub-1168261283036318/7798111185'],
    AdKey.nativeNotch: ['', 'ca-app-pub-1168261283036318/1719927617', 'ca-app-pub-1168261283036318/6616891458'],
    AdKey.nativeHowTo: ['', 'ca-app-pub-1168261283036318/3591412483', 'ca-app-pub-1168261283036318/3502361690'],
    AdKey.bannerEditor: ['', 'ca-app-pub-1168261283036318/4525093894', 'ca-app-pub-1168261283036318/3310790000'],
    AdKey.bannerNotch: ['', 'ca-app-pub-1168261283036318/4525093894', 'ca-app-pub-1168261283036318/3310790000'],
    AdKey.nativeAdjust: ['', 'ca-app-pub-1168261283036318/9965249148', 'ca-app-pub-1168261283036318/8616368834'],
    AdKey.nativeSearch: ['', 'ca-app-pub-1168261283036318/3308341454', 'ca-app-pub-1168261283036318/5112238090'],
    AdKey.nativeFavorites: ['', 'ca-app-pub-1168261283036318/9314386146', 'ca-app-pub-1168261283036318/9613769044'],
    AdKey.nativeExit: ['', 'ca-app-pub-1168261283036318/8608322481', 'ca-app-pub-1168261283036318/2189280023'],
    AdKey.nativeUninstall: [
      'ca-app-pub-1168261283036318/8850565298',
      'ca-app-pub-1168261283036318/7771298245',
      'ca-app-pub-1168261283036318/6146838343',
    ],
    AdKey.interstitialUninstall: [
      'ca-app-pub-1168261283036318/7907029617',
      'ca-app-pub-1168261283036318/7360234705',
      'ca-app-pub-1168261283036318/2626782772',
    ],
    AdKey.interstitialHome: ['', 'ca-app-pub-1168261283036318/3048360694', 'ca-app-pub-1168261283036318/4920666401'],
    AdKey.interstitialViewMore: [
      '',
      'ca-app-pub-1168261283036318/5742485999',
      'ca-app-pub-1168261283036318/3607584732',
    ],
    AdKey.interstitialIsland: ['', 'ca-app-pub-1168261283036318/5291380653', 'ca-app-pub-1168261283036318/6485029510'],
    AdKey.interstitialCustomize: [
      '',
      'ca-app-pub-1168261283036318/5986028570',
      'ca-app-pub-1168261283036318/3736285084',
    ],
    AdKey.interstitialIcon: ['', 'ca-app-pub-1168261283036318/3711219029', 'ca-app-pub-1168261283036318/6920143782'],
    AdKey.interstitialBackground: [
      '',
      'ca-app-pub-1168261283036318/9122814453',
      'ca-app-pub-1168261283036318/7250035017',
    ],
    AdKey.interstitialAccess: ['', 'ca-app-pub-1168261283036318/1803240989', 'ca-app-pub-1168261283036318/5171947847'],
    AdKey.rewardedUnlock: ['', 'ca-app-pub-1168261283036318/4237832631', 'ca-app-pub-1168261283036318/8315704677'],
    AdKey.appOpen: ['', 'ca-app-pub-1168261283036318/3208269100', 'ca-app-pub-1168261283036318/5415490429'],
  };

  static List<String> forPlacement(AdKey key) {
    final testId = switch (key) {
      AdKey.rewardedUnlock => _testRewarded,
      AdKey.appOpen => _testAppOpen,
      _ when key.name.startsWith('banner') => _testBanner,
      _ when key.name.startsWith('interstitial') => _testInterstitial,
      _ => _testNative,
    };
    return orderAdUnitIds(
      isTestMode ? [testId, testId, testId] : realByPlacement[key] ?? const [],
      RemoteConfigService.getGoogleAdsPriorityForKey(key.key),
    );
  }
}
