import 'package:flutter/services.dart';

import '../notification_strings.dart';

/// Copy/eligibility bridge only. Android owns the indefinite 21–24h alarm chain.
class RecurringReminderService {
  RecurringReminderService._();

  static const payload = 'recurring_reminder';
  static const launchAction = 'reminder';
  static const _channel = MethodChannel('battery_retention');

  static Future<int?> configure({required bool enabled}) => _channel.invokeMethod<int>('configure', {
    'enabled': enabled,
    'title': NotificationStrings.oneHourTitle,
    'body': NotificationStrings.oneHourBody,
    'button': NotificationStrings.exploreStyles,
    'channel': NotificationStrings.oneHourChannelName,
    'description': NotificationStrings.channelDescription,
  });
}
