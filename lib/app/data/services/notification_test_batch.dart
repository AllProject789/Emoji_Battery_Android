import 'package:flutter/foundation.dart';

/// Temporary device-test campaign, enabled only by an explicit build define.
/// Native alarms survive ordinary process death; returning/tapping never cancels
/// the remaining notifications. A new batch can start once all three have fired. Home, permission grant and
/// lifecycle transitions all share the same idempotent start operation.
class NotificationTestBatch {
  NotificationTestBatch({
    required this.isEligible,
    required this.hasPending,
    required this.schedule,
    required this.cancelAll,
    required this.log,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  static const enabled = bool.fromEnvironment('NOTIFICATION_TEST_369');
  static const minutes = [3, 6, 9];
  static int idFor(int minute) => 2300 + minute;
  static String payloadFor(int minute) => 'notification_test_${minute}m';
  static int? minutesForPayload(String? payload) {
    for (final minute in minutes) {
      if (payload == payloadFor(minute)) return minute;
    }
    return null;
  }

  final Future<bool> Function() isEligible;
  final Future<bool> Function() hasPending;
  final Future<void> Function(int minute, DateTime fire) schedule;
  final Future<void> Function() cancelAll;
  final void Function(String) log;
  final DateTime Function() now;
  Future<void> _queue = Future<void>.value();

  Future<void> start() {
    final startedAt = now();
    _queue = _queue
        .then((_) async {
          if (!await isEligible() || await hasPending()) return;
          try {
            for (final minute in minutes) {
              await schedule(minute, startedAt.add(Duration(minutes: minute)));
            }
          } catch (_) {
            await cancelAll(); // Do not leave a partially scheduled batch.
            rethrow;
          }
          for (final minute in minutes) {
            log('BT_NOTIF_TEST_${minute}M_SCHEDULED');
          }
        })
        .catchError((Object error) {
          debugPrint('[Notification] test batch failed: $error');
          log('BT_NOTIF_TEST_FAILED');
        });
    return _queue;
  }
}
