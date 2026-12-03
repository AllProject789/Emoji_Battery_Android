import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../data/services/app_state_service.dart';
import '../model/catalog_item.dart';
import '../theme/app_colors.dart';
import 'app_image.dart';
import 'tap_effect.dart';

/// Square item tile (lilac border, ♡ favourite top-right, 👑 badge if locked).
/// Used by Home rows, View More grids, editor grids, troll grid, favourites.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.selected = false,
    this.showFavorite = true,
    this.showLock = true,
    this.size,
    this.padding = 12,
    this.borderColor = AppColors.lilac,
    this.borderWidth = 1.5,
    this.staticPetPreview = false,
  });

  /// Inner padding around the thumbnail (design px). Use smaller for wide tiles.
  final double padding;

  /// Optional emphasis for catalog sections; other grids retain their defaults.
  final Color borderColor;
  final double borderWidth;
  final bool staticPetPreview;

  final CatalogItem item;
  final VoidCallback? onTap;
  final bool selected;
  final bool showFavorite;

  /// Show the 👑 badge on locked items (hidden on Home rows).
  final bool showLock;

  /// Fixed square size (design px). Null = fill parent (grids).
  final double? size;

  @override
  Widget build(BuildContext context) {
    final state = AppStateService.to;
    return TapEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        width: size?.r,
        height: size?.r,
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceTint : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.md.r),
          border: Border.all(color: selected ? AppColors.primary : borderColor, width: selected ? 2.5 : borderWidth),
          boxShadow: selected ? AppShadows.glow : AppShadows.soft,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(padding.r),
                child: ItemThumb(item, staticPetPreview: staticPetPreview),
              ),
            ),
            if (showFavorite)
              Positioned(
                top: 4.r,
                right: 4.r,
                child: GestureDetector(
                  onTap: () => state.toggleFavorite(item.id),
                  child: Obx(() {
                    final fav = state.favorites.contains(item.id);
                    return AnimatedSwitcher(
                      duration: AppMotion.fast,
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Icon(
                        fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        key: ValueKey(fav),
                        size: 18.r,
                        color: AppColors.primary,
                      ),
                    );
                  }),
                ),
              ),
            if (showLock)
              Positioned(
                top: 4.r,
                left: 4.r,
                child: Obx(() {
                  if (!state.isLocked(item)) return const SizedBox.shrink();
                  return Container(
                    padding: EdgeInsets.all(3.r),
                    decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                    child: Icon(Icons.workspace_premium_rounded, size: 12.r, color: AppColors.white),
                  );
                }),
              ),
            if (selected)
              Positioned(
                bottom: 4.r,
                right: 4.r,
                child: Icon(Icons.check_circle_rounded, size: 18.r, color: AppColors.primary),
              ),
          ],
        ),
      ),
    );
  }
}
