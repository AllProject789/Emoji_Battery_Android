import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/ad_keys.dart';
import '../../../model/catalog_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../home/widgets/item_grid.dart';
import '../controllers/category_controller.dart';

/// View More: header, category pill row, 3-col grid that swaps on selection.
class CategoryView extends GetView<CategoryController> {
  const CategoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          Obx(
            () => AnimatedSwitcher(
              duration: AppMotion.fast,
              child: SimpleScreenHeader(
                key: ValueKey(controller.categoryId.value),
                title: controller.category.displayTitle,
              ),
            ),
          ),
          SizedBox(
            height: 44.h,
            child: Obx(() {
              final selected = controller.categoryId.value;
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                itemCount: controller.categories.length,
                separatorBuilder: (_, _) => SizedBox(width: 8.w),
                itemBuilder: (_, i) {
                  final c = controller.categories[i];
                  return _CategoryPill(category: c, selected: c.id == selected, onTap: () => controller.select(c.id));
                },
              );
            }),
          ).animate().fadeIn(duration: AppMotion.medium).slideX(begin: 0.08, curve: Curves.easeOutCubic),
          SizedBox(height: 8.h),
          Expanded(
            child: Obx(() {
              final id = controller.categoryId.value;
              final items = controller.items;
              return AnimatedSwitcher(
                duration: AppMotion.medium,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: CustomScrollView(
                  key: ValueKey(id),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                      sliver: ItemSliverGrid(
                        items: items,
                        onTap: controller.openItem,
                        selectedId: controller.selectedId,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          NativeAdCard(
            margin: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 8.h),
            placement: AdKey.nativeViewMore,
            height: 190,
            refreshOnSelection: controller.categoryId,
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.category, required this.selected, required this.onTap});

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppGradients.brand : null,
          color: selected ? null : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.pill.r),
          border: Border.all(color: selected ? AppColors.white.withValues(alpha: 0) : AppColors.lilacStrong),
        ),
        child: Text(
          category.displayTitle,
          style: AppTextStyles.subtitle(fontSize: 14, color: selected ? AppColors.white : AppColors.textPrimary),
        ),
      ),
    );
  }
}
