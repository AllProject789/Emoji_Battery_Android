import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Sends Flutter framework errors and uncaught async errors to Firebase Crashlytics.
/// Never throws; collection is release-only so debug runs don't skew crash-free metrics.
class CrashlyticsService {
  CrashlyticsService._();

  static bool _ready = false;

  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) return;
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      _ready = true;
    } catch (e) {
      debugPrint('[Crashlytics] init failed: $e');
    }
  }

  /// A caught exception worth seeing in the console as a non-fatal.
  static Future<void> recordError(Object error, StackTrace? stack, {String? reason, bool fatal = false}) async {
    if (!_ready) return;
    try {
      await FirebaseCrashlytics.instance.recordError(error, stack, reason: reason, fatal: fatal);
    } catch (_) {}
  }

  /// Breadcrumb that appears inside the next crash report (e.g. current screen).
  static void log(String message) {
    if (!_ready) return;
    try {
      FirebaseCrashlytics.instance.log(message);
    } catch (_) {}
  }
}
