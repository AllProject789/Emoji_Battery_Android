import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../Widgets/status_bar_preview.dart';
import '../../../data/app_strings.dart';
import '../../../data/editor_strings.dart';
import '../../../theme/app_colors.dart';
import '../controllers/editor_controller.dart';
import 'widgets/editor_sections.dart';

/// Status Bar Custom (/editor): pinned header + live preview, one scrolling card of
/// collapsible sections, sticky Apply + native ad at the bottom (target 13–16).
class EditorView extends GetView<EditorController> {
  const EditorView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.onBackPressed();
      },
      child: GradientScaffold(
        body: Column(
          children: [
            SimpleScreenHeader(title: EditorStrings.title, onBack: controller.onBackPressed),
            Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 14.h),
                  child: Obx(() => StatusBarPreview(config: controller.draft.value, radius: AppRadii.pill)),
                )
                .animate()
                .fadeIn(duration: AppMotion.medium)
                .slideY(begin: -0.3, curve: Curves.easeOutCubic)
                .scaleXY(begin: 0.96, curve: Curves.easeOutBack),
            Expanded(child: _card()),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 10.h),
              child: Obx(
                () => AppGradientButton(
                  title: AppStrings.apply,
                  onPressed: controller.applying.value ? null : controller.apply,
                ),
              ),
            ).animate().fadeIn(delay: AppMotion.fast, duration: AppMotion.medium).slideY(begin: 0.4),
            // Both entry paths use the same media native layout as Home.
            Obx(
              () => NativeAdCard(
                margin: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
                key: ValueKey(controller.nativeAdRevision.value),
                placement: controller.openedWithItem ? AdKey.nativeEditor : AdKey.nativeStatusBar,
                refreshOnSelection: controller.nativeAdSelection,
                height: 190,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: AppCard(
        padding: EdgeInsets.zero,
        radius: AppRadii.lg,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.lg.r),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(12.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children:
                  [
                        for (final s in EditorSection.values)
                          // Remove this `if` to bring it back — its code is intact in editor_sections.dart.
                          if (s != EditorSection.size)
                            Padding(
                              padding: EdgeInsets.only(bottom: s == EditorSection.values.last ? 0 : 12.h),
                              child: EditorSectionView(s),
                            ),
                      ]
                      .animate(interval: AppMotion.stagger)
                      .fadeIn(duration: AppMotion.medium)
                      .slideY(begin: 0.15, curve: Curves.easeOutCubic),
            ),
          ),
        ),
      ),
    );
  }
}
