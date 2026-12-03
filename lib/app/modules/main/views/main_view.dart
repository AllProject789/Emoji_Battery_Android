import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/floating_drops.dart';
import '../../../Widgets/scroll_motion.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/app_image.dart';
import '../../../data/services/app_state_service.dart';
import '../../../theme/app_icons.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../data/app_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../customize/views/customize_view.dart';
import '../../home/views/home_view.dart';
import '../../settings/views/settings_view.dart';
import '../controllers/main_controller.dart';
import '../widgets/main_bottom_nav.dart';

/// Shell: pinned header, tab body (kept alive), bottom nav, banner ad.
class MainShellView extends GetView<MainShellController> {
  const MainShellView({super.key});

  static const _tabs = <Widget>[HomeView(), CustomizeView(), SettingsView()];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.handleBack();
      },
      child: GradientScaffold(
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_Header(controller: controller)],
              ).animate().fadeIn(duration: AppMotion.medium).slideY(begin: -0.1, curve: Curves.easeOutCubic),
            ),
            Expanded(
              // Ambient bubbles live in the shell → the same light background on Home, Customize and Setting.
              // Vertical scrolling in any tab pauses the always-on ambient animations (ScrollMotion) until it settles.
              child: NotificationListener<ScrollNotification>(
                onNotification: ScrollMotion.onNotification,
                child: Stack(
                  children: [
                    // Muted while a tab scrolls (it builds 18 gradient shaders per frame); resumes right after.
                    Positioned.fill(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: ScrollMotion.active,
                        child: const FloatingDrops(),
                        builder: (_, scrolling, child) => TickerMode(enabled: !scrolling, child: child!),
                      ),
                    ),
                    Obx(() => _TabStack(index: controller.tabIndex.value, children: _tabs)),
                  ],
                ),
              ),
            ),
            Obx(() => MainBottomNav(index: controller.tabIndex.value, onSelect: controller.selectTab)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final MainShellController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(AppStrings.shortName, maxLines: 1, style: AppTextStyles.title(fontSize: 18))),
        RoundIconButton(
          icon: Icons.search_rounded,
          track: 'search',
          size: 38,
          background: AppColors.headerButton.withValues(alpha: 0.5),
          onPressed: controller.openSearch,
        ),
        SizedBox(width: 10.w),
        // Premium users no longer see the crown (nor its gap).
        Obx(() {
          if (AppStateService.to.isPremium.value) return const SizedBox.shrink();
          return Padding(
            // Directional so the gap stays between crown and heart in RTL (Arabic) too.
            padding: EdgeInsetsDirectional.only(end: 10.w),
            child: RoundIconButton(
              icon: Icons.workspace_premium_rounded,
              track: 'premium',
              size: 38,
              background: AppColors.headerButton.withValues(alpha: 0.5),
              color: AppColors.gold,
              iconWidget: controller.isOpeningPaywall.value
                  ? const Padding(
                      padding: EdgeInsets.all(3),
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  : const AppImage(
                      AppIcons.crownIcon,
                      fallback: Icon(Icons.workspace_premium_rounded, color: AppColors.gold),
                    ),
              onPressed: controller.isOpeningPaywall.value ? null : controller.openPremium,
            ),
          );
        }),
        RoundIconButton(
          icon: Icons.favorite_rounded,
          track: 'favorites',
          size: 38,
          background: AppColors.headerButton.withValues(alpha: 0.5),
          onPressed: controller.openFavorites,
        ),
      ],
    );
  }
}

/// IndexedStack-like: every tab stays alive; the active one fades + slides in.
class _TabStack extends StatelessWidget {
  const _TabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (var i = 0; i < children.length; i++)
          Positioned.fill(
            // TickerMode must sit INSIDE the fade/slide: when it wrapped them, the
            // outgoing tab's fade-out was muted too, so hidden tabs stayed visible.
            child: IgnorePointer(
              ignoring: i != index,
              child: AnimatedOpacity(
                opacity: i == index ? 1 : 0,
                duration: AppMotion.medium,
                curve: Curves.easeOut,
                child: AnimatedSlide(
                  offset: i == index ? Offset.zero : const Offset(0, 0.03),
                  duration: AppMotion.medium,
                  curve: Curves.easeOutCubic,
                  child: TickerMode(enabled: i == index, child: children[i]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
