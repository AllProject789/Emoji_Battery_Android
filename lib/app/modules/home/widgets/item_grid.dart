import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/item_card.dart';
import '../../../model/catalog_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// 3-column grid of [ItemCard]s as a sliver, with a short staggered pop-in.
class ItemSliverGrid extends StatelessWidget {
  const ItemSliverGrid({super.key, required this.items, required this.onTap, this.selectedId});

  final List<CatalogItem> items;
  final ValueChanged<CatalogItem> onTap;

  /// Item drawn with the selected border (editor pick mode).
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return SliverGrid.builder(
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12.h,
        crossAxisSpacing: 12.w,
      ),
      itemBuilder: (_, i) => ItemCard(item: items[i], selected: items[i].id == selectedId, onTap: () => onTap(items[i]))
          .animate(key: ValueKey(items[i].id), delay: AppMotion.stagger * (i % 12) * 0.5)
          .fadeIn(duration: AppMotion.medium)
          .scaleXY(begin: 0.9, curve: Curves.easeOutBack),
    );
  }
}

/// Friendly empty state: illustration (emoji fallback) + title + body.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.image,
    required this.fallbackEmoji,
    required this.title,
    required this.body,
  });

  final String image;
  final String fallbackEmoji;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children:
            [
                  AppImage(
                    image,
                    width: 140.r,
                    height: 140.r,
                    fallback: Center(
                      child: Text(fallbackEmoji, style: TextStyle(fontSize: 72.sp)),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Text(title, textAlign: TextAlign.center, style: AppTextStyles.title()),
                  SizedBox(height: 4.h),
                  Text(body, textAlign: TextAlign.center, style: AppTextStyles.body()),
                ]
                .animate(interval: AppMotion.stagger)
                .fadeIn(duration: AppMotion.medium)
                .slideY(begin: 0.15, curve: Curves.easeOutCubic),
      ),
    );
  }
}
