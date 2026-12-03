import 'dart:async';

import 'package:battery_customize/app/data/services/notification_test_batch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late bool eligible;
  late Set<int> pending;
  late List<(int, DateTime)> scheduled;
  late List<String> events;
  int? failMinute;
  Completer<void>? loading;

  NotificationTestBatch create() => NotificationTestBatch(
    now: () => now,
    isEligible: () async => eligible,
    hasPending: () async => pending.isNotEmpty,
    schedule: (minute, fire) async {
      await loading?.future;
      if (minute == failMinute) throw StateError('native error');
      pending.add(minute);
      scheduled.add((minute, fire));
    },
    cancelAll: () async => pending.clear(),
    log: events.add,
  );

  setUp(() {
    now = DateTime(2026, 12, 1, 12);
    eligible = true;
    pending = {};
    scheduled = [];
    events = [];
    failMinute = null;
    loading = null;
  });

  test('Home start without leaving schedules distinct notifications at 3, 6, 9 minutes', () async {
    await create().start();
    expect(scheduled, [
      (3, now.add(const Duration(minutes: 3))),
      (6, now.add(const Duration(minutes: 6))),
      (9, now.add(const Duration(minutes: 9))),
    ]);
    expect(NotificationTestBatch.minutes.map(NotificationTestBatch.idFor).toSet(), hasLength(3));
    for (final minute in NotificationTestBatch.minutes) {
      expect(NotificationTestBatch.minutesForPayload(NotificationTestBatch.payloadFor(minute)), minute);
    }
    expect(NotificationTestBatch.minutesForPayload('one_hour_reminder'), isNull);
    for (final event in events) {
      expect(event, startsWith('BT_NOTIF_TEST_'));
      expect(event.length, lessThan(40));
    }
  });

  test('rapid repeated departures retain original batch without resetting deadlines', () async {
    loading = Completer<void>();
    final batch = create();
    final first = batch.start();
    now = now.add(const Duration(minutes: 1));
    final second = batch.start();
    loading!.complete();
    await Future.wait([first, second]);
    expect(scheduled, hasLength(3));
    expect(scheduled.first.$2, DateTime(2026, 12, 1, 12, 3));
  });

  test('restart with any remaining native alarm preserves it; completed batch can rearm', () async {
    await create().start();
    pending.remove(3);
    now = now.add(const Duration(minutes: 4));
    await create().start();
    expect(scheduled, hasLength(3));
    pending.clear();
    await create().start();
    expect(scheduled, hasLength(6));
    expect(scheduled[3].$2, now.add(const Duration(minutes: 3)));
  });

  test('disabled notifications never schedule a batch', () async {
    eligible = false;
    await create().start();
    expect(scheduled, isEmpty);
  });

  test('grant after Home starts the batch without requiring a pause or restart', () async {
    final batch = create();
    eligible = false;
    await batch.start();
    expect(scheduled, isEmpty);
    eligible = true;
    now = now.add(const Duration(minutes: 2));
    await batch.start();
    expect(scheduled.first, (3, DateTime(2026, 12, 1, 12, 5)));
    // Home/resume/permission callbacks do not reset an existing schedule.
    await batch.start();
    expect(scheduled, hasLength(3));
  });

  test('partial native failure rolls back and next departure can retry', () async {
    failMinute = 6;
    final batch = create();
    await batch.start();
    expect(pending, isEmpty);
    expect(events, ['BT_NOTIF_TEST_FAILED']);
    failMinute = null;
    await batch.start();
    expect(pending, {3, 6, 9});
  });
}
