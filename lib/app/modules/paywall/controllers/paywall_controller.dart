import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart' show CustomerInfo, Offering, PurchasesError, StoreTransaction;

import '../../../data/paywall_strings.dart';
import '../../../data/services/analytics_events.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/remote_config_service.dart';
import '../../../data/services/subscription_service.dart';
import '../../../data/services/overlay_service.dart';
import '../../../helper/app_toast.dart';

/// How the paywall route ended (the route result; null/closed = user left without buying).
enum PaywallOutcome { closed, purchased, restored }

/// State of the full-screen paywall route (args: `{'source': String, 'offering': Offering}`).
/// The close X is hidden for [closeDelay] after the native paywall's first committed frame (0 = immediately).
class PaywallController extends GetxController {
  PaywallController({String? source, Offering? offering, Duration? closeDelay, Future<bool> Function()? waitForFrame})
    : _source = source,
      _offering = offering,
      _closeDelay = closeDelay,
      _waitForFrame = waitForFrame ?? OverlayService.waitForPaywallFrame;

  final String? _source;
  final Offering? _offering;
  final Duration? _closeDelay;
  final Future<bool> Function() _waitForFrame;
  final RxBool contentReady = false.obs;

  String get source => _source ?? (Get.arguments as Map?)?['source'] as String? ?? 'unknown';
  Offering? get offering => _offering ?? (Get.arguments as Map?)?['offering'] as Offering?;
  bool get isAutomatic => (Get.arguments as Map?)?['auto'] == true;
  Duration get closeDelay => _closeDelay ?? Duration(seconds: RemoteConfigService.getPaywallCloseDelaySeconds());

  /// Close X visible + tappable (and Android back allowed).
  final RxBool closeVisible = false.obs;
  Timer? _timer;
  bool _finished = false;

  @override
  void onReady() {
    super.onReady();
    unawaited(_waitUntilRendered());
  }

  Future<void> _waitUntilRendered() async {
    var ready = false;
    try {
      ready = await _waitForFrame();
    } catch (e) {
      debugPrint('[Paywall] render wait failed: $e');
    }
    if (isClosed || _finished) return;
    if (!ready) {
      AnalyticsService.logEvent(AnalyticsEvents.paywallFailed(source));
      // Read before popping: Get.arguments then belongs to the underlying Home route.
      final notifyUser = !isAutomatic;
      _finish(PaywallOutcome.closed);
      if (notifyUser) showAppToast(PaywallStrings.unavailable, success: false);
      return;
    }
    contentReady.value = true;
    final onRendered = (Get.arguments as Map?)?['onRendered'];
    if (onRendered is void Function()) onRendered();
    debugPrint('[Paywall] first native frame ready; revealing paywall');
    startCloseTimer();
  }

  void startCloseTimer() {
    _timer?.cancel();
    final delay = closeDelay;
    if (delay <= Duration.zero) {
      closeVisible.value = true;
      return;
    }
    _timer = Timer(delay, () => closeVisible.value = true);
  }

  /// Our X / back once visible. Ignored while hidden.
  void close() {
    if (!closeVisible.value) return;
    _finish(PaywallOutcome.closed);
  }

  void onPurchaseStarted(Object package) => debugPrint('[Paywall] purchase started');

  void onPurchaseCompleted(CustomerInfo info, StoreTransaction transaction) {
    debugPrint('[Paywall] purchase completed product=${transaction.productIdentifier}');
    SubscriptionService.maybe?.applyCustomerInfo(info);
    _finish(PaywallOutcome.purchased);
  }

  void onRestoreCompleted(CustomerInfo info) {
    final premium = SubscriptionService.maybe?.applyCustomerInfo(info) ?? false;
    debugPrint('[Paywall] restore completed premium=$premium');
    if (premium) _finish(PaywallOutcome.restored);
  }

  void onPurchaseCancelled() => debugPrint('[Paywall] purchase cancelled');

  void onPurchaseError(PurchasesError error) {
    debugPrint('[Paywall] purchase error: ${error.message}');
    AnalyticsService.logEvent(AnalyticsEvents.paywallFailed(source));
    showAppToast(PaywallStrings.failed, success: false);
  }

  void onRestoreError(PurchasesError error) => debugPrint('[Paywall] restore error: ${error.message}');

  /// The dashboard design's own dismiss (should be removed there); treated like our X.
  void onDismiss() {
    debugPrint('[Paywall] paywall onDismiss');
    _finish(PaywallOutcome.closed);
  }

  /// true while closing: the native paywall is already hidden and the gradient behind it is dropped, so the
  /// route's last frames show the previous screen, not RevenueCat's view being resized as it is torn down.
  final RxBool closing = false.obs;

  Future<void> _finish(PaywallOutcome outcome) async {
    if (_finished) return;
    _finished = true;
    if (contentReady.value) {
      closing.value = true;
      try {
        await OverlayService.hidePaywallView();
      } catch (_) {}
      await WidgetsBinding.instance.endOfFrame;
    }
    if (outcome == PaywallOutcome.closed && contentReady.value) {
      await AdService.maybe?.showSubscriptionCloseInterstitial();
    }
    Get.back(result: outcome);
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
