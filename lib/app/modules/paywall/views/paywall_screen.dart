import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart' as rc_ui;

import '../../../data/services/tap_analytics.dart';
import '../../../theme/app_colors.dart';
import '../controllers/paywall_controller.dart';

const _paywallSystemUi = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarDividerColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Full-screen host for the RevenueCat dashboard paywall (embedded view) with OUR close X on top-right.
/// The X is laid out from frame one (Opacity + IgnorePointer, no jump) but invisible and untappable until
/// [PaywallController.closeVisible]; Android back is blocked until then too.
class PaywallScreen extends GetView<PaywallController> {
  const PaywallScreen({super.key, this.paywallBuilder});

  /// Test hook: replaces the real embedded paywall.
  final Widget Function(PaywallController controller)? paywallBuilder;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _paywallSystemUi,
      child: Obx(
        () => PopScope(
          // Back goes through the same close as the X (hide the native view first, then pop).
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) controller.close();
          },
          child: Scaffold(
            // Transparent until Android commits the native view: the previous page and its inline loader stay visible.
            backgroundColor: Colors.transparent,
            body: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  ignoring: !controller.contentReady.value,
                  child: Transform.translate(
                    key: const ValueKey('paywall_content'),
                    // Render at its real size and opacity. A one-physical-pixel strip keeps Android drawing
                    // while the previous route remains visible; reveal only translates the same native view.
                    offset: Offset(
                      controller.contentReady.value
                          ? 0
                          : -MediaQuery.sizeOf(context).width + 1 / MediaQuery.devicePixelRatioOf(context),
                      0,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (!controller.closing.value)
                          const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.page)),
                        paywallBuilder?.call(controller) ?? _embedded(),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8.h,
                  right: 12.w,
                  child: IgnorePointer(
                    ignoring: !controller.closeVisible.value,
                    child: AnimatedOpacity(
                      opacity: controller.closeVisible.value ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: TrackTap(
                        'paywall_close',
                        child: GestureDetector(
                          key: const ValueKey('paywall_close'),
                          behavior: HitTestBehavior.opaque,
                          onTap: controller.close,
                          child: Container(
                            width: 36.r,
                            height: 36.r,
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              boxShadow: AppShadows.soft,
                            ),
                            child: Icon(Icons.close_rounded, size: 22.r, color: AppColors.primary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _embedded() {
    return rc_ui.PaywallView(
      offering: controller.offering,
      androidPlatformViewMode: rc_ui.AndroidPlatformViewMode.hybridComposition,
      displayCloseButton: false,
      onPurchaseStarted: controller.onPurchaseStarted,
      onPurchaseCompleted: controller.onPurchaseCompleted,
      onPurchaseCancelled: controller.onPurchaseCancelled,
      onPurchaseError: controller.onPurchaseError,
      onRestoreCompleted: controller.onRestoreCompleted,
      onRestoreError: controller.onRestoreError,
      onDismiss: controller.onDismiss,
    );
  }
}
