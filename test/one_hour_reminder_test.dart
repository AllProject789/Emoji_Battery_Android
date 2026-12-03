import 'dart:async';

import 'package:battery_customize/app/data/services/analytics_events.dart';
import 'package:battery_customize/app/data/services/one_hour_reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  DateTime? fire;
  late bool complete;
  late bool eligible;
  late bool pending;
  late bool fail;
  late List<String> events;
  late List<DateTime> schedules;
  Completer<void>? scheduling;

  OneHourReminder create() => OneHourReminder(
    now: () => now,
    readFireTime: () => fire,
    writeFireTime: (value) async => fire = value,
    isComplete: () => complete,
    markComplete: () async => complete = true,
    isEligible: () async => eligible,
    isPending: () async => pending,
    schedule: (value) async {
      if (fail) throw StateError('native failure');
      await scheduling?.future;
      schedules.add(value);
      pending = true;
    },
    cancel: () async => pending = false,
    log: events.add,
  );

  setUp(() {
    now = DateTime(2026, 12, 1, 12);
    fire = null;
    complete = false;
    eligible = true;
    pending = false;
    fail = false;
    events = [];
    schedules = [];
    scheduling = null;
  });

  test('leaving queues exactly one OS alarm an hour later, duplicate pause ignored', () async {
    final reminder = create();
    await reminder.background();
    await reminder.background();
    expect(schedules, [DateTime(2026, 12, 1, 13)]);
    expect(events, [AnalyticsEvents.notif1hScheduled]);
  });

  test('return before delivery cancels; next departure starts a fresh hour', () async {
    final reminder = create();
    await reminder.background();
    now = now.add(const Duration(minutes: 20));
    await reminder.foreground();
    expect(pending, false);
    expect(fire, null);
    expect(complete, false);
    await reminder.background();
    expect(schedules.last, DateTime(2026, 12, 1, 13, 20));
    expect(events, contains(AnalyticsEvents.notif1hCancelled));
  });

  test('cold return after OS consumed alarm prevents all future reminders', () async {
    await create().background();
    pending = false; // native receiver fired while Dart process was dead
    now = now.add(const Duration(hours: 2));
    final restarted = create();
    await restarted.foreground();
    await restarted.background();
    expect(complete, true);
    expect(schedules, hasLength(1));
  });

  test('overdue alarm delayed by Android is cancelled when user is back', () async {
    final reminder = create();
    await reminder.background();
    now = now.add(const Duration(hours: 3));
    await reminder.foreground();
    expect(pending, false);
    expect(complete, false);
  });

  test('notification-disabled or onboarding-incomplete users get no schedule', () async {
    eligible = false;
    await create().background();
    expect(schedules, isEmpty);
    expect(events, isEmpty);
    expect(fire, null);
  });

  test('native failure clears reservation and permits retry', () async {
    fail = true;
    final reminder = create();
    await reminder.background();
    expect(fire, null);
    expect(events, [AnalyticsEvents.notif1hFailed]);
    fail = false;
    await reminder.background();
    expect(schedules, hasLength(1));
  });

  test('rapid resume waits for native schedule then cancels it', () async {
    scheduling = Completer<void>();
    final reminder = create();
    final pause = reminder.background();
    final resume = reminder.foreground();
    scheduling!.complete();
    await Future.wait([pause, resume]);
    expect(pending, false);
    expect(fire, null);
    expect(events, [AnalyticsEvents.notif1hScheduled, AnalyticsEvents.notif1hCancelled]);
  });

  test('tap is distinct from daily reminder analytics and completes across restart', () async {
    final reminder = create();
    await reminder.background();
    await reminder.tapped();
    await create().background();
    expect(schedules, hasLength(1));
    expect(events.last, AnalyticsEvents.notif1hTap);
    for (final name in [
      AnalyticsEvents.notif1hScheduled,
      AnalyticsEvents.notif1hCancelled,
      AnalyticsEvents.notif1hFailed,
      AnalyticsEvents.notif1hTap,
    ]) {
      expect(name, startsWith('BT_NOTIF_1H_'));
      expect(name.length, lessThan(40));
    }
  });
}
