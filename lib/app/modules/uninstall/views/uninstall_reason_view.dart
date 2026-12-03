import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/ad_keys.dart';
import '../../../data/uninstall_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/uninstall_controller.dart';

/// Launcher "Uninstall" shortcut, screen 2: pick a reason, Uninstall → interstitial → system App info.
class UninstallReasonView extends GetView<UninstallReasonController> {
  const UninstallReasonView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.cancel();
      },
      child: GradientScaffold(
        body: Column(
          children: [
            SimpleScreenHeader(title: UninstallStrings.whyTitle, onBack: controller.cancel),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
                child: Column(
                  children: [
                    for (final (id, label) in UninstallStrings.reasons) ...[
                      Obx(
                        () => _ReasonRow(
                          label: label,
                          on: controller.selected.value == id,
                          onTap: () => controller.select(id),
                        ),
                      ),
                      SizedBox(height: 10.h),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 0),
              child: Row(
                children: [
                  Expanded(
                    child: AppOutlinedButton(title: UninstallStrings.cancel, onPressed: controller.cancel),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: AppGradientButton(title: UninstallStrings.uninstall, onPressed: controller.confirm),
                  ),
                ],
              ),
            ),
            NativeAdCard(
              placement: AdKey.nativeUninstall,
              cacheNextOnLeave: false, // no preload in the uninstall flow
              // No-fill keeps the slot: Cancel / Uninstall stay put instead of dropping to the screen edge.
              reserveSpaceOnFailure: true,
              height: AdKey.nativeUninstall.nativeStyle.height,
              margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      scale: 0.98,
      child: AppCard(
        borderColor: on ? AppColors.primary : AppColors.lilac,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.subtitle(fontSize: 16))),
            Container(
              width: 24.r,
              height: 24.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: on ? AppGradients.brand : null,
                border: on ? null : Border.all(color: AppColors.primary, width: 1.8),
              ),
              child: on ? Icon(Icons.check_rounded, size: 16.r, color: AppColors.white) : null,
            ),
          ],
        ),
      ),
    );
  }
}
