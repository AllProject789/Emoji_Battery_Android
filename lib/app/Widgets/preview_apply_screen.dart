import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../data/app_strings.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';
import 'custom_btn.dart';
import 'simple_screen_header.dart';
import 'scroll_down_hint.dart';

/// Shared editor shell: pinned header, scrolling preview/content, sticky Apply.
class PreviewApplyScreen extends StatelessWidget {
  const PreviewApplyScreen({
    super.key,
    required this.title,
    required this.preview,
    required this.children,
    required this.onApply,
    this.belowApply,
    this.previewGap = 14,
    this.bottomAd,
    this.aboveApply,
    this.showScrollHint = false,
  });
  final String title;
  final Widget preview;
  final List<Widget> children;
  final VoidCallback onApply;
  final Widget? belowApply;
  final double previewGap;

  /// Optional gutter arrow when more scroll content is below the viewport.
  final bool showScrollHint;

  /// Pinned under the Apply button (e.g. the Notch screen's expanded banner).
  final Widget? bottomAd;

  /// Pinned above Apply, outside the scrolling preview and controls.
  final Widget? aboveApply;

  @override
  Widget build(BuildContext context) {
    final scroll = SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [preview, SizedBox(height: previewGap.h), ...children]
            .animate(interval: AppMotion.stagger)
            .fadeIn(duration: AppMotion.medium)
            .slideY(begin: 0.1, curve: Curves.easeOutCubic),
      ),
    );
    return GradientScaffold(
      body: Column(
        children: [
          SimpleScreenHeader(title: title),
          Expanded(child: showScrollHint ? ScrollDownHint(child: scroll) : scroll),
          ?aboveApply,
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 12.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppGradientButton(title: AppStrings.apply, onPressed: onApply),
                ?belowApply,
              ],
            ),
          ),
          ?bottomAd,
        ],
      ),
    );
  }
}
