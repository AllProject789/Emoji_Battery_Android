import 'package:battery_customize/app/data/notification_strings.dart';
import 'package:battery_customize/app/data/services/analytics_events.dart';
import 'package:battery_customize/app/data/translations/app_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  test('every message has translated title and body, and analytics names are valid', () {
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en');
    for (var i = 0; i < NotificationStrings.messageCount; i++) {
      final (title, body) = NotificationStrings.message(i);
      expect(title.trim(), isNotEmpty);
      expect(body.trim(), isNotEmpty);
    }
    for (final name in [
      AnalyticsEvents.notifPermissionAllow,
      AnalyticsEvents.notifPermissionDeny,
      AnalyticsEvents.notifScheduled,
      AnalyticsEvents.notifTap,
    ]) {
      expect(name, startsWith('BT_'));
      expect(name.length, lessThanOrEqualTo(AnalyticsEvents.maxLength));
    }
  });
}
