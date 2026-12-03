import 'dart:async';
import 'dart:convert';

import 'package:battery_customize/app/data/ad_ids.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/firebase_config_source.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Source implements RemoteConfigSource {
  final controller = StreamController<Set<String>>.broadcast(sync: true);
  String defaults = '';
  String? cached;
  String? fetched;
  bool offline = false;
  Completer<void>? fetchGate;
  int fetches = 0;
  int activations = 0;

  @override
  Future<void> configure(String bundledJson) async => defaults = bundledJson;
  @override
  String get activeJson => cached ?? defaults;
  @override
  bool get hasRemoteValue => cached != null;
  @override
  Stream<Set<String>> get updates => controller.stream;
  @override
  Future<void> fetchAndActivate() async {
    fetches++;
    if (offline) throw StateError('offline');
    if (fetchGate != null) await fetchGate!.future;
    if (fetched != null) cached = fetched;
  }

  @override
  Future<void> activate() async {
    activations++;
    cached = fetched;
  }

  void publish(String? json, {String key = RemoteConfigService.parameterKey}) {
    fetched = json;
    controller.add({key});
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Source source;
  final disabledHome = jsonEncode({
    'initialFlowAds': {'nat_home': false, 'int_home_count': 5},
    'preloadAds': {'nat_home': false},
    'googleAdsPriority': {
      'nat_home': [3, 2, 1],
    },
  });

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    await RemoteConfigService.disconnect();
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    await RemoteConfigService.initialize();
    source = _Source()..offline = true;
  });
  tearDown(() async {
    await RemoteConfigService.disconnect();
    await source.controller.close();
  });

  test('first install offline uses bundled defaults', () async {
    await RemoteConfigService.connect(source: source);
    await RemoteConfigService.initialFetchFuture;
    await flush();
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isTrue);
    expect(RemoteConfigService.getGoogleAdsPriorityForKey('nat_home'), [3]);
    expect(source.defaults, contains('nat_ob_full'));
  });

  test('cached last-good config is applied offline; omitted keys keep bundled defaults', () async {
    await StorageService.setLastGoodRemoteConfig(disabledHome);
    await RemoteConfigService.connect(source: source);
    await flush();
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isFalse);
    expect(RemoteConfigService.shouldShowAdForKey('nat_pet'), isTrue);
    expect(RemoteConfigService.getGoogleAdsPriorityForKey('nat_home'), [3, 2, 1]);
  });

  test('remote preload keys are opt-in even when bundled defaults enable them', () async {
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_unlock'), isTrue);
    source.cached = jsonEncode({
      'preloadAds': {'nat_home': true, 'rew_free': false},
    });
    await RemoteConfigService.connect(source: source);
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_home'), isTrue);
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_unlock'), isFalse);
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_lang_en'), isFalse);
    expect(RemoteConfigService.shouldPreloadAdForKey('rew_free'), isFalse);
    expect(RemoteConfigService.shouldPreloadAdForKey('int_battery'), isFalse);
    source.publish(
      jsonEncode({
        'initialFlowAds': {'nat_home': true},
      }),
    );
    await flush();
    expect(RemoteConfigService.getPreloadAdsConfig(), isEmpty);
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_home'), isFalse);
  });

  test('splash can start but ad startup waits for fetched priorities instead of cached tiers', () async {
    source.offline = false;
    source.cached = disabledHome;
    source.fetched = jsonEncode({
      'googleAdsPriority': {
        'nat_home': [3],
      },
    });
    source.fetchGate = Completer<void>();
    await RemoteConfigService.connect(source: source);
    List<String>? requestedIds;
    final adStartup = RemoteConfigService.initialFetchFuture!.then((_) {
      requestedIds = AdIds.forPlacement(AdKey.nativeHome);
    });
    await flush();
    expect(source.fetches, 1);
    expect(source.fetchGate!.isCompleted, isFalse);
    expect(requestedIds, isNull);
    source.fetchGate!.complete();
    await adStartup;
    expect(RemoteConfigService.getGoogleAdsPriorityForKey('nat_home'), [3]);
    expect(requestedIds, AdIds.isTestMode ? hasLength(1) : [AdIds.realByPlacement[AdKey.nativeHome]![2]]);
  });

  test('initial fetch timeout releases ad startup and late config still activates', () async {
    source.offline = false;
    source.fetchGate = Completer<void>();
    source.fetched = disabledHome;
    await RemoteConfigService.connect(source: source);
    var readyForAds = false;
    final startup = RemoteConfigService.initialFetchFuture!.then((_) => readyForAds = true);
    await flush();
    expect(readyForAds, isFalse);
    await startup.timeout(const Duration(seconds: 10));
    expect(readyForAds, isTrue);
    source.fetchGate!.complete();
    await flush();
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isFalse);
  });

  test('foreground publish activates and notifies without restart, then survives offline restart', () async {
    await RemoteConfigService.connect(source: source);
    await flush();
    final before = RemoteConfigService.revision.value;
    source.publish(disabledHome);
    await flush();
    expect(source.activations, 1);
    expect(RemoteConfigService.revision.value, before + 1);
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isFalse);
    expect(RemoteConfigService.shouldPreloadAdForKey('nat_home'), isFalse);
    expect(RemoteConfigService.getAdsFlowCountForKey('int_home'), 5);
    expect(StorageService.lastGoodRemoteConfig, disabledHome);
    await RemoteConfigService.disconnect();
    await source.controller.close();
    await RemoteConfigService.initialize();
    source = _Source()..offline = true;
    await RemoteConfigService.connect(source: source);
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isFalse);
  });

  test('malformed published values retain last-good config and cache', () async {
    source.cached = disabledHome;
    await RemoteConfigService.connect(source: source);
    await flush();
    final revision = RemoteConfigService.revision.value;
    for (final invalid in [
      '{',
      '[]',
      '{}',
      '{"initialFlowAds":false}',
      '{"initialFlowAds":{"nat_home":"true"}}',
      '{"initialFlowAds":{"int_home_count":"invalid"}}',
      '{"preloadAds":null}',
      '{"googleAdsPriority":{"nat_home":[0,4]}}',
    ]) {
      source.publish(invalid);
      await flush();
      expect(RemoteConfigService.revision.value, revision);
      expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isFalse);
      expect(StorageService.lastGoodRemoteConfig, disabledHome);
    }
  });

  test('invalid Firebase cache does not replace last-good offline config', () async {
    await StorageService.setLastGoodRemoteConfig(disabledHome);
    source.cached = '{bad';
    await RemoteConfigService.connect(source: source);
    await flush();
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isFalse);
  });

  test('unrelated shared-project parameter updates are ignored', () async {
    await RemoteConfigService.connect(source: source);
    await flush();
    source.publish(disabledHome, key: 'ANOTHER_APP');
    await flush();
    expect(source.activations, 0);
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isTrue);
  });

  test('removing parameter restores bundled defaults', () async {
    source.cached = disabledHome;
    await RemoteConfigService.connect(source: source);
    await flush();
    source.publish(null);
    await flush();
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isTrue);
  });

  test('resume requests a refresh after offline background time', () async {
    await RemoteConfigService.connect(source: source);
    await flush();
    final before = source.fetches;
    source.offline = false;
    source.fetched = disabledHome;
    WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await flush();
    expect(source.fetches, before + 1);
    expect(RemoteConfigService.shouldShowAdForKey('nat_home'), isFalse);
  });
}
