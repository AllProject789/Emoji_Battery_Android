import 'package:battery_customize/app/data/notification_strings.dart';
import 'package:battery_customize/app/data/services/analytics_events.dart';
import 'package:battery_customize/app/data/services/recurring_reminder_service.dart';
import 'package:battery_customize/app/data/translations/app_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('battery_retention');
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    Get.addTranslations(AppTranslations().keys);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return 123;
    });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    Get.reset();
  });

  test('native bridge receives saved-language artwork copy and explicit eligibility', () async {
    for (final locale in AppTranslations.supportedLocales) {
      Get.locale = locale;
      expect(await RecurringReminderService.configure(enabled: true), 123);
      final args = calls.last.arguments as Map;
      expect(calls.last.method, 'configure');
      expect(args['enabled'], true);
      expect(args['title'], NotificationStrings.oneHourTitle);
      expect(args['body'], NotificationStrings.oneHourBody);
      expect(args['button'], NotificationStrings.exploreStyles);
    }
    await RecurringReminderService.configure(enabled: false);
    expect((calls.last.arguments as Map)['enabled'], false);
  });

  test('recurring analytics use a separate shared prefix without 1H, below 40 chars', () {
    Get.locale = const Locale('en');
    for (final name in [
      AnalyticsEvents.notifRepeatScheduled,
      AnalyticsEvents.notifRepeatPosted,
      AnalyticsEvents.notifRepeatTap,
      AnalyticsEvents.notifRepeatCancelled,
      AnalyticsEvents.notifRepeatFailed,
    ]) {
      expect(name, startsWith('BT_NOTIF_REPEAT_'));
      expect(name, isNot(contains('1H')));
      expect(name.length, lessThan(40));
    }
  });
}
