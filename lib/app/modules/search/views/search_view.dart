import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/home_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../../home/widgets/item_grid.dart';
import '../controllers/search_controller.dart';
import '../../../data/services/tap_analytics.dart';

/// Search Template: field, Most Searched chips, Recommend / results grid, pinned Home-style native.
class TemplateSearchView extends GetView<TemplateSearchController> {
  const TemplateSearchView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      safeBottom: false,
      bottomNavigationBar: SafeArea(
        top: false,
        child: NativeAdCard(
          margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
          placement: AdKey.nativeSearch,
          height: 190,
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: controller.focusNode.unfocus,
        child: Column(
          children: [
            SimpleScreenHeader(title: HomeStrings.searchTitle),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 10.h),
              child: _SearchField(controller: controller),
            ).animate().fadeIn(duration: AppMotion.medium).slideY(begin: -0.2, curve: Curves.easeOutCubic),
            Expanded(
              child: Obx(() {
                final hasQuery = controller.hasQuery;
                final results = controller.results;
                return AnimatedSwitcher(
                  duration: AppMotion.medium,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: !hasQuery
                      ? _Discover(key: const ValueKey('discover'), controller: controller)
                      : results.isEmpty
                      ? SingleChildScrollView(
                          key: ValueKey('empty'),
                          child: EmptyState(
                            image: AppIcons.emptySearch,
                            fallbackEmoji: '🔍',
                            title: HomeStrings.noResultsTitle,
                            body: HomeStrings.noResultsBody,
                          ),
                        )
                      : CustomScrollView(
                          key: ValueKey('results_${controller.query.value.trim().toLowerCase()}'),
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              sliver: SliverToBoxAdapter(child: BarLabel(HomeStrings.results)),
                            ),
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 24.h),
                              sliver: ItemSliverGrid(items: results, onTap: controller.openItem),
                            ),
                          ],
                        ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});
  final TemplateSearchController controller;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.md.r),
      borderSide: const BorderSide(color: AppColors.lilacStrong, width: 2),
    );
    return TextField(
      controller: controller.textController,
      focusNode: controller.focusNode,
      onChanged: controller.onChanged,
      textInputAction: TextInputAction.search,
      cursorColor: AppColors.primary,
      style: AppTextStyles.subtitle(fontSize: 15),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.white,
        hintText: HomeStrings.searchHint,
        hintStyle: AppTextStyles.body(fontSize: 15),
        contentPadding: EdgeInsets.symmetric(vertical: 12.h),
        prefixIcon: Icon(Icons.search_rounded, color: AppColors.textSecondary, size: 24.r),
        suffixIcon: Obx(
          () => AnimatedSwitcher(
            duration: AppMotion.fast,
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: controller.query.value.isEmpty
                ? const SizedBox.shrink(key: ValueKey('none'))
                : IconButton(
                    key: const ValueKey('clear'),
                    onPressed: controller.clear,
                    icon: TrackTap(
                      'clear',
                      child: Icon(Icons.cancel_rounded, color: AppColors.lilacStrong, size: 22.r),
                    ),
                  ),
          ),
        ),
        enabledBorder: border,
        border: border,
        focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      ),
    );
  }
}

class _Discover extends StatelessWidget {
  const _Discover({super.key, required this.controller});
  final TemplateSearchController controller;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children:
                  [
                        BarLabel(HomeStrings.mostSearched),
                        SizedBox(height: 10.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: [
                            for (final chip in controller.chips)
                              _SearchChip(label: chip.tr, onTap: () => controller.applyChip(chip.tr)),
                          ],
                        ),
                        SizedBox(height: 18.h),
                        BarLabel(HomeStrings.recommend),
                      ]
                      .animate(interval: AppMotion.stagger)
                      .fadeIn(duration: AppMotion.medium)
                      .slideY(begin: 0.1, curve: Curves.easeOutCubic),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 24.h),
          sliver: ItemSliverGrid(items: controller.recommended, onTap: controller.openItem),
        ),
      ],
    );
  }
}

class _SearchChip extends StatelessWidget {
  const _SearchChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.pill.r),
          border: Border.all(color: AppColors.lilacStrong, width: 1.5),
        ),
        child: Text(label, style: AppTextStyles.subtitle(fontSize: 14)),
      ),
    );
  }
}
