import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart' show Offering;
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart' as rc_ui;

import '../data/services/app_state_service.dart';

/// Mounts RevenueCat's embedded paywall view once, invisibly and off-screen, early after Splash, then removes it
/// (short-lived on purpose: a persistent shared view caused an ANR in nutrition_tracker). It gives the platform view
/// and its image loader a first run so the real paywall route builds faster. Android only, only when an offering
/// exists, never for premium users, cancelled the moment the real paywall opens.
class RevenueCatPaywallWarmup {
  RevenueCatPaywallWarmup._();

  static const hold = Duration(seconds: 4);
  static bool _started = false;
  static OverlayEntry? _entry;
  static Timer? _timer;
  static int _generation = 0;

  static Future<void> start(Future<Offering?> offeringFuture) async {
    if (_started || !Platform.isAndroid) return;
    _started = true;
    final generation = _generation;
    try {
      final offering = await offeringFuture;
      if (generation != _generation || offering == null || AppStateService.to.isPremium.value) return;
      await WidgetsBinding.instance.endOfFrame;
      if (generation != _generation) return;
      final overlay = Get.key.currentState?.overlay;
      if (overlay == null) return;
      final size = Get.size;
      _entry = OverlayEntry(
        builder: (_) => Positioned(
          left: -(size.width + 100),
          top: 0,
          width: size.width,
          height: size.height,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: rc_ui.PaywallView(
                offering: offering,
                displayCloseButton: false,
                androidPlatformViewMode: rc_ui.AndroidPlatformViewMode.hybridComposition,
              ),
            ),
          ),
        ),
      );
      overlay.insert(_entry!);
      debugPrint('[Paywall] warm-up: mounted off-screen paywall');
      _timer = Timer(hold, cancel);
    } catch (e) {
      debugPrint('[Paywall] warm-up failed: $e');
      cancel();
    }
  }

  /// Removes the warm-up view (also called right before the real paywall opens).
  static void cancel() {
    _generation++;
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}
