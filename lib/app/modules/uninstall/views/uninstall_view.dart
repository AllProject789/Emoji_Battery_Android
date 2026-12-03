import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/ad_keys.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/uninstall_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/uninstall_controller.dart';

/// Launcher "Uninstall" shortcut, screen 1. The Home-style native is floats over the BOTTOM; the page scrolls behind it and its measured height pads the scroll end,
/// so every button and the "Still want to uninstall" link can be scrolled into view (a failed ad collapses and leaves no gap).
class UninstallView extends GetView<UninstallController> {
  const UninstallView({super.key});

  /// Room the floating native takes at the bottom (slot + margins); none when no ad will show (premium / off).
  static double get _adSpace =>
      (AdService.maybe?.willShow(AdKey.nativeUninstall) ?? false) ? AdKey.nativeUninstall.nativeStyle.height + 10.h : 0;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.goHome();
      },
      child: GradientScaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                // Bottom padding = the floating ad's slot, so the last link can be scrolled above it.
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h + _adSpace),
                child: Column(
                  children: [
                    AppImage(
                      AppIcons.uninstallSorry,
                      height: 165.h,
                      fallback: Icon(Icons.sentiment_dissatisfied_rounded, size: 96.r, color: AppColors.primary),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      UninstallStrings.sorryTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.heading(fontSize: 22),
                    ),
                    SizedBox(height: 12.h),
                    _IssueRow(
                      text: UninstallStrings.iconWrong,
                      action: UninstallStrings.fixIt,
                      onTap: controller.keepApp,
                    ),
                    SizedBox(height: 10.h),
                    _IssueRow(
                      text: UninstallStrings.downloadFailed,
                      action: UninstallStrings.tryAgain,
                      onTap: controller.keepApp,
                    ),
                    SizedBox(height: 18.h),
                    AppGradientButton(title: UninstallStrings.keepApp, onPressed: controller.keepApp),
                    // Pushes the link under the floating ad: the user scrolls to reveal it.
                    SizedBox(height: 16.h),
                    TapEffect(
                      onTap: controller.stillUninstall,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 12.w),
                        child: Text(
                          UninstallStrings.stillUninstall,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.subtitle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                          ).copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Back arrow pinned in the screen's top-left corner (stays put while the page scrolls).
            PositionedDirectional(
              top: 4.h,
              start: 4.w,
              child: IconButton(
                onPressed: controller.goHome,
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 22.r),
              ),
            ),
            // Floats over the bottom: the page scrolls BEHIND it.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ColoredBox(
                color: AppColors.bgBottom,
                child: NativeAdCard(
                  placement: AdKey.nativeUninstall,
                  cacheNextOnLeave: false, // no preload in the uninstall flow
                  height: AdKey.nativeUninstall.nativeStyle.height,
                  margin: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 6.h),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({required this.text, required this.action, required this.onTap});
  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      child: Row(
        children: [
          Expanded(child: Text(text, style: AppTextStyles.subtitle(fontSize: 15))),
          SizedBox(width: 10.w),
          SmallGradientPill(title: action, onPressed: onTap),
        ],
      ),
    );
  }
}
