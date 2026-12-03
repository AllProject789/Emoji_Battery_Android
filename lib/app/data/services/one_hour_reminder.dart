import 'dart:async';

import 'package:flutter/foundation.dart';

import 'analytics_events.dart';

/// OS-backed, once-per-install reminder. Pending alarms are cancelled on return;
/// an alarm already consumed by Android is never scheduled a second time.
class OneHourReminder {
  OneHourReminder({
    required this.readFireTime,
    required this.writeFireTime,
    required this.isComplete,
    required this.markComplete,
    required this.isEligible,
    required this.isPending,
    required this.schedule,
    required this.cancel,
    required this.log,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  static const delay = Duration(hours: 1);
  final DateTime? Function() readFireTime;
  final Future<void> Function(DateTime?) writeFireTime;
  final bool Function() isComplete;
  final Future<void> Function() markComplete;
  final Future<bool> Function() isEligible;
  final Future<bool> Function() isPending;
  final Future<void> Function(DateTime) schedule;
  final Future<void> Function() cancel;
  final void Function(String) log;
  final DateTime Function() now;
  Future<void> _queue = Future<void>.value();

  // Serialize lifecycle changes: a quick resume must cancel even an in-flight schedule.
  Future<void> _run(Future<void> Function() action) {
    _queue = _queue.then((_) => action()).catchError((Object error) {
      debugPrint('[Notification] one-hour reminder failed: $error');
      log(AnalyticsEvents.notif1hFailed);
    });
    return _queue;
  }

  Future<void> background() {
    final leftAt = now();
    return _run(() async {
      if (isComplete() || readFireTime() != null || !await isEligible()) return;
      final fire = leftAt.add(delay);
      // Persist first, so process death after native scheduling cannot create a duplicate.
      await writeFireTime(fire);
      try {
        await schedule(fire);
      } catch (_) {
        await writeFireTime(null);
        rethrow;
      }
      log(AnalyticsEvents.notif1hScheduled);
    });
  }

  /// Also called at startup, before registering the lifecycle observer.
  Future<void> foreground() => _run(() async {
    if (isComplete() || readFireTime() == null) return;
    if (await isPending()) {
      // Includes overdue alarms delayed by Doze: do not deliver while the user is back.
      await cancel();
      await writeFireTime(null);
      log(AnalyticsEvents.notif1hCancelled);
    } else {
      await markComplete();
      await writeFireTime(null);
      // Not a delivery/impression event: Android may have blocked or removed it.
    }
  });

  Future<void> tapped() => _run(() async {
    await markComplete();
    await writeFireTime(null);
    log(AnalyticsEvents.notif1hTap);
  });
}
