import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../routes/app_pages.dart';
import '../mock_catalog.dart';
import '../notification_strings.dart';
import 'ad_service.dart';
import 'analytics_events.dart';
import 'analytics_service.dart';
import 'one_hour_reminder.dart';
import 'notification_test_batch.dart';
import 'storage_service.dart';
import 'recurring_reminder_service.dart';

/// Native recurring inactivity reminder plus a one-time one-hour return reminder.
/// Call `await NotificationService.init()` in main() (fail-soft, bounded) and
/// `NotificationService.configureRecurringReminder()` once per launch (idempotent).
///
/// The OS permission prompt is NEVER shown by scheduling; only [requestPermissionOnce] shows it, once ever
/// (persisted flag), from Home's first load and never while [deferPermissionPrompt] is set (paywall open) or
/// another sheet is in front. A denied permission just means the queued notification is not delivered.
class NotificationService {
  NotificationService._();

  static const int dailyReminderId = 2001;
  static const int oneHourReminderId = 2002;
  static const String oneHourPayload = 'one_hour_reminder';
  static const String _oneHourChannel = 'one_hour_reminder';
  static final _lifecycle = _ReminderLifecycle();
  static OneHourReminder? _oneHour;
  static NotificationTestBatch? _testBatch;

  static const String dailyPayload = 'daily_reminder';

  static const Duration _nativeCallTimeout = Duration(seconds: 5);

  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Set while a paywall (or anything else that must not be covered by the OS prompt) is open.
  static bool deferPermissionPrompt = false;

  /// Payload of a notification that cold-started the app; consumed by [handlePendingTap].
  static String? _pendingPayload;

  static Future<void> init() async {
    if (!Platform.isAndroid) return;
    try {
      tz_data.initializeTimeZones();
      await _refreshLocalTimezone();
      await _initPlugin().timeout(const Duration(seconds: 8));
      _ready = true;
      await _local.cancel(id: dailyReminderId); // retire the old fixed 19:00 reminder
      _oneHour = OneHourReminder(
        readFireTime: () => StorageService.oneHourReminderFireTime,
        writeFireTime: StorageService.setOneHourReminderFireTime,
        isComplete: () => StorageService.oneHourReminderComplete,
        markComplete: StorageService.completeOneHourReminder,
        isEligible: () async => StorageService.onboardingDone && await _areEnabled(),
        isPending: () async => (await _local.pendingNotificationRequests().timeout(
          _nativeCallTimeout,
        )).any((n) => n.id == oneHourReminderId),
        schedule: _scheduleOneHour,
        cancel: () => _local.cancel(id: oneHourReminderId),
        log: (name) => unawaited(AnalyticsService.logEvent(name)),
      );
      if (NotificationTestBatch.enabled) {
        // Isolate the temporary campaign without changing the production completion preferences.
        await _local.cancel(id: dailyReminderId);
        await _local.cancel(id: oneHourReminderId);
        await StorageService.setOneHourReminderFireTime(null);
        _testBatch = NotificationTestBatch(
          isEligible: () async => StorageService.onboardingDone && await _areEnabled(),
          hasPending: () async => (await _local.pendingNotificationRequests().timeout(
            _nativeCallTimeout,
          )).any((n) => NotificationTestBatch.minutes.any((minute) => n.id == NotificationTestBatch.idFor(minute))),
          schedule: _scheduleTestNotification,
          cancelAll: _cancelTestNotifications,
          log: (name) => unawaited(AnalyticsService.logEvent(name)),
        );
        if (_isCollectionPayload(_pendingPayload)) _recordTap(_pendingPayload!);
        debugPrint('[Notification] TEMP test mode: +3/+6/+9 minutes, retained on resume/tap');
      } else {
        await _cancelTestNotifications();
        if (_pendingPayload == oneHourPayload) {
          await _oneHour!.tapped();
        } else {
          await _oneHour!.foreground();
        }
      }
      WidgetsBinding.instance.addObserver(_lifecycle);
      debugPrint('[Notification] init ok tz=${tz.local.name}');
    } catch (e) {
      debugPrint('[Notification] init failed (notifications disabled this launch): $e');
    }
  }

  static Future<void> _initPlugin() async {
    await _local.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_notify')),
      onDidReceiveNotificationResponse: (response) => handleTap(response.payload),
    );
    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _pendingPayload = launch!.notificationResponse?.payload;
      debugPrint('[Notification] cold start from tap payload=$_pendingPayload');
    }
  }

  static Future<void> _refreshLocalTimezone() async {
    try {
      final zone = await FlutterTimezone.getLocalTimezone().timeout(_nativeCallTimeout);
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      debugPrint('[Notification] timezone detection failed, keeping ${tz.local.name}: $e');
    }
  }

  /// Notification body and Explore action share the same destination and event.
  static void handleTap(String? payload) {
    debugPrint('[Notification] tap payload=$payload');
    if (_isCollectionPayload(payload)) {
      _recordTap(payload!);
      _pendingPayload = payload;
      AdService.maybe?.skipNextAppOpen();
      if (Get.currentRoute == Routes.main) {
        handlePendingTap();
      } else if (Get.currentRoute != Routes.splash && Get.key.currentState != null) {
        Get.offAllNamed(Routes.main);
      }
    } else {
      AnalyticsService.logEvent(AnalyticsEvents.notifTap);
    }
  }

  /// Called from Home after startup routing; never push a destination over Splash.
  /// Returns true when the reminder owns navigation (skip automatic paywall).
  static bool handlePendingTap() {
    final payload = _pendingPayload;
    if (payload == null || Get.currentRoute != Routes.main) return false;
    _pendingPayload = null;
    if (_isCollectionPayload(payload)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.currentRoute == Routes.main) {
          Get.toNamed(Routes.category, arguments: {'categoryId': MockCatalog.categories.first.id});
        }
      });
      WidgetsBinding.instance.ensureVisualUpdate();
      return true;
    }
    handleTap(payload);
    return false;
  }

  /// Finish native scheduling before the explicit Exit action tears down Flutter.
  static Future<void> scheduleOnExit() async {
    if (NotificationTestBatch.enabled) {
      await startTestReminderIfReady();
    } else {
      await configureRecurringReminder();
      await _oneHour?.background();
    }
  }

  /// The temporary test must also work when the user never leaves the app.
  static Future<void> startTestReminderIfReady() async {
    if (!NotificationTestBatch.enabled || !_ready) return;
    await _testBatch?.start();
  }

  static bool _isCollectionPayload(String? payload) =>
      payload == oneHourPayload ||
      payload == RecurringReminderService.payload ||
      NotificationTestBatch.minutesForPayload(payload) != null;

  static void _recordTap(String payload) {
    if (payload == RecurringReminderService.payload) {
      AnalyticsService.logEvent(AnalyticsEvents.notifRepeatTap);
      return;
    }
    final minute = NotificationTestBatch.minutesForPayload(payload);
    if (minute != null) {
      AnalyticsService.logEvent('BT_NOTIF_TEST_${minute}M_TAP');
    } else if (!NotificationTestBatch.enabled) {
      unawaited(_oneHour?.tapped());
    }
  }

  static Future<void> _cancelTestNotifications() async {
    for (final minute in NotificationTestBatch.minutes) {
      await _local.cancel(id: NotificationTestBatch.idFor(minute));
    }
  }

  static Future<void> _scheduleTestNotification(int minute, DateTime fire) async {
    final canExact =
        await _local
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications() ??
        false;
    await _scheduleCollectionNotification(
      fire,
      id: NotificationTestBatch.idFor(minute),
      payload: NotificationTestBatch.payloadFor(minute),
      title: '[TEST ${minute}m] ${NotificationStrings.oneHourTitle}',
      mode: canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    debugPrint('[Notification] test ${minute}m scheduled=$fire exact=$canExact');
  }

  static Future<void> _scheduleOneHour(DateTime fire) => _scheduleCollectionNotification(fire);

  static Future<void> _scheduleCollectionNotification(
    DateTime fire, {
    int id = oneHourReminderId,
    String payload = oneHourPayload,
    String? title,
    AndroidScheduleMode mode = AndroidScheduleMode.inexactAllowWhileIdle,
  }) async {
    final art = await rootBundle.load('assets/images/brand/app_icon.webp');
    await _local.zonedSchedule(
      id: id,
      title: title ?? NotificationStrings.oneHourTitle,
      body: NotificationStrings.oneHourBody,
      scheduledDate: tz.TZDateTime.from(fire, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _oneHourChannel,
          NotificationStrings.oneHourChannelName,
          channelDescription: NotificationStrings.channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          largeIcon: ByteArrayAndroidBitmap(art.buffer.asUint8List(art.offsetInBytes, art.lengthInBytes)),
          styleInformation: BigTextStyleInformation(NotificationStrings.oneHourBody),
          actions: [AndroidNotificationAction('explore', NotificationStrings.exploreStyles, showsUserInterface: true)],
        ),
      ),
      androidScheduleMode: mode,
      payload: payload,
    );
  }

  // --- Permission ----------------------------------------------------------

  /// Asks for POST_NOTIFICATIONS exactly once, ever. Never throws.
  static Future<void> requestPermissionOnce() async {
    if (!_ready) return;
    if (deferPermissionPrompt) {
      debugPrint('[Notification] permission prompt deferred (paywall open)');
      return;
    }
    if (StorageService.notificationPermissionRequested) {
      await startTestReminderIfReady();
      await configureRecurringReminder();
      return;
    }
    await StorageService.setNotificationPermissionRequested();
    final granted = await requestPermission();
    if (granted) await configureRecurringReminder();
  }

  static Future<bool> requestPermission() async {
    var granted = false;
    try {
      // The system dialog resumes the host Activity afterwards: not an "app return" for Welcome Back / app-open.
      AdService.maybe?.skipNextAppOpen();
      granted =
          await _local
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    } catch (e) {
      debugPrint('[Notification] permission request failed: $e');
    }
    debugPrint('[Notification] permission ${granted ? 'ALLOWED' : 'DENIED'}');
    AnalyticsService.logEvent(granted ? AnalyticsEvents.notifPermissionAllow : AnalyticsEvents.notifPermissionDeny);
    if (granted) {
      await startTestReminderIfReady();
      await configureRecurringReminder();
    }
    return granted;
  }

  static Future<bool> _areEnabled() async {
    try {
      return await _local
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.areNotificationsEnabled() ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Native lifecycle callbacks arm one recurring alarm after departure and cancel it on return.
  /// The receiver reschedules after every delivery, even if Flutter never starts again.
  static Future<void> configureRecurringReminder() async {
    if (!_ready) return;
    try {
      await RecurringReminderService.configure(
        enabled: !NotificationTestBatch.enabled && StorageService.onboardingDone && await _areEnabled(),
      ).timeout(_nativeCallTimeout);
    } catch (e) {
      debugPrint('[Notification] recurring configure failed: $e');
      AnalyticsService.logEvent(AnalyticsEvents.notifRepeatFailed);
    }
  }
}

/// Paused means the app left the foreground (Home, Back/Exit or Recents).
/// No Dart timer is needed after this schedules the Android alarm.
class _ReminderLifecycle with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(NotificationService.scheduleOnExit());
    if (state == AppLifecycleState.resumed) {
      if (NotificationTestBatch.enabled) {
        unawaited(NotificationService.startTestReminderIfReady());
      } else {
        unawaited(NotificationService._oneHour?.foreground());
        unawaited(NotificationService.configureRecurringReminder());
      }
    }
  }
}
