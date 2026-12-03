import 'package:battery_customize/app/data/language_strings.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/data/services/subscription_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('purchases_flutter');
  final calls = <MethodCall>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  test('every picker language maps to the corresponding dashboard locale', () async {
    for (final language in LanguageOption.all) {
      await StorageService.setLanguageCode(language.code);
      final expected = switch (language.code) {
        'en' => 'en-US',
        'pt' => 'pt-BR',
        _ => language.code,
      };
      expect(SubscriptionService.paywallLocale, expected);
    }
    await StorageService.setLanguageCode('unknown');
    expect(SubscriptionService.paywallLocale, 'en-US');
  });

  test('saved language is sent to native SDK and subsequent changes invalidate cached offerings', () async {
    final service = SubscriptionService()..configured.value = true;
    await StorageService.setLanguageCode('hi');
    await service.syncPaywallLocale();
    expect(calls.single.method, 'overridePreferredUILocale');
    expect(calls.single.arguments, {'locale': 'hi'});
    await service.syncPaywallLocale();
    expect(calls, hasLength(1));
    await StorageService.setLanguageCode('pt');
    await service.syncPaywallLocale();
    expect(calls.last.arguments, {'locale': 'pt-BR'});
  });

  test('language selected before configure is applied when SDK is ready', () async {
    final service = SubscriptionService();
    await StorageService.setLanguageCode('de');
    await service.syncPaywallLocale();
    expect(calls, isEmpty);
    service.configured.value = true;
    await service.syncPaywallLocale();
    expect(calls.single.arguments, {'locale': 'de'});
  });

  test('failed locale update can be retried before opening paywall', () async {
    final service = SubscriptionService()..configured.value = true;
    var attempts = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (++attempts == 1) throw PlatformException(code: 'temporary');
      return null;
    });
    await service.syncPaywallLocale();
    await service.syncPaywallLocale();
    expect(attempts, 2);
  });
}
