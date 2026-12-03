import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/preview_apply_screen.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/permission_strings.dart';
import '../../../data/pet_strings.dart';
import '../../../model/status_bar_config.dart';
import '../../../routes/app_pages.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../editor/views/widgets/editor_widgets.dart';
import '../../permission/accessibility_permission_sheet.dart';
import '../controllers/pet_controller.dart';

/// "Get Your Pet" (reference Pet On Screen): enable switch, 6 pet slots (✕ removes),
/// Add Pet on Screen (category tabs + grid), sticky Apply.
class PetView extends GetView<PetController> {
  const PetView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Backing out with Accessibility still off: offer the permission sheet (own wording) over the previous screen.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          offerAccessibilityOnLeave(title: PermissionStrings.petTitle, intro: PermissionStrings.petIntro);
        }
      },
      child: PreviewApplyScreen(
        title: PetStrings.title,
        onApply: controller.apply,
        preview: _EnableCard(controller: controller),
        aboveApply: NativeAdCard(
          margin: EdgeInsets.symmetric(horizontal: 16.w),
          placement: AdKey.nativePet,
          height: 88,
        ),
        children: [
          _SlotsCard(controller: controller),
          SizedBox(height: 14.h),
          _LibraryCard(controller: controller),
        ],
      ),
    );
  }
}

/// Lilac bordered row like Home's Enable card.
class _EnableCard extends StatelessWidget {
  const _EnableCard({required this.controller});
  final PetController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56.h,
      padding: EdgeInsets.only(left: 18.w, right: 10.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(AppRadii.md.r),
        border: Border.all(color: AppColors.primary, width: 1.5),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              PetStrings.enable,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.subtitle(fontSize: 14).copyWith(height: 1.15),
            ),
          ),
          Obx(() => Switch(value: controller.enabled, onChanged: controller.setEnabled)),
        ],
      ),
    );
  }
}

class _SlotsCard extends StatelessWidget {
  const _SlotsCard({required this.controller});
  final PetController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final pets = controller.pets;
      final positions = controller.availablePositions;
      final dim = !controller.enabled;
      return AnimatedOpacity(
        duration: AppMotion.fast,
        opacity: dim ? 0.5 : 1,
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: StatusBarConfig.maxPets,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10.h,
            crossAxisSpacing: 10.w,
          ),
          itemBuilder: (_, i) {
            final unlocked = positions.contains(i);
            final petIndex = positions.indexOf(i);
            final item = petIndex >= 0 && petIndex < pets.length ? MockCatalog.byId(pets[petIndex]) : null;
            return AnimatedSwitcher(
              duration: AppMotion.fast,
              // Fill the grid cell (default layout centres + shrinks the slot).
              layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
              child: item == null
                  ? _EmptySlot(
                      key: ValueKey('position-$i-$unlocked'),
                      position: i,
                      locked: !unlocked,
                      onTap: () => controller.openPosition(i),
                    )
                  : _FilledSlot(
                      key: ValueKey(item.id),
                      child: ItemThumb(item, staticPetPreview: true),
                      onRemove: () => controller.remove(petIndex),
                    ),
            );
          },
        ),
      );
    });
  }
}

class _FilledSlot extends StatelessWidget {
  const _FilledSlot({super.key, required this.child, required this.onRemove});
  final Widget child;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.md.r),
        border: Border.all(color: AppColors.lilac, width: 1.5),
        boxShadow: AppShadows.soft,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(padding: EdgeInsets.all(10.r), child: child),
          ),
          Positioned(
            right: 2.w,
            top: 2.h,
            child: TapEffect(
              onTap: onRemove,
              child: Padding(
                padding: EdgeInsets.all(6.r),
                child: Icon(Icons.close_rounded, size: 18.r, color: AppColors.textPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The first position is free; additional positions are unlocked permanently with a reward.
class _EmptySlot extends StatelessWidget {
  const _EmptySlot({super.key, required this.position, required this.locked, required this.onTap});
  final int position;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${locked ? PetStrings.unlockPosition : PetStrings.addSlot} ${position + 1}',
      child: TapEffect(
        key: ValueKey('pet-position-$position'),
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedRRectPainter(color: AppColors.primary.withValues(alpha: 0.55), radius: AppRadii.md.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34.r,
                height: 34.r,
                decoration: BoxDecoration(color: AppColors.surfaceTint, shape: BoxShape.circle),
                child: Icon(locked ? Icons.lock_rounded : Icons.add_rounded, size: 22.r, color: AppColors.primary),
              ),
              SizedBox(height: 2.h),
              Text(
                locked ? PetStrings.locked : PetStrings.addSlot,
                style: AppTextStyles.subtitle(fontSize: 13, color: AppColors.primary).copyWith(height: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) => old.color != color || old.radius != radius;
}

class _LibraryCard extends StatelessWidget {
  const _LibraryCard({required this.controller});
  final PetController controller;

  static const _previewCount = 3;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(PetStrings.addPet, style: AppTextStyles.title(fontSize: 18))),
              ViewMorePill(onPressed: () => Get.toNamed(Routes.petLibrary)),
            ],
          ),
          SizedBox(height: 4.h),
          Text(PetStrings.hint, style: AppTextStyles.caption(color: AppColors.textSecondary)),
          SizedBox(height: 10.h),
          if (controller.categories.length > 1) ...[
            Obx(
              () => CategoryTabs(
                categories: controller.categories,
                selectedId: controller.tab.value,
                onSelect: controller.selectTab,
              ),
            ),
            SizedBox(height: 10.h),
          ],
          Obx(() {
            // Short preview only (one row) — the rest of this category, and every other
            // category, lives behind "View More" (`PetLibraryView`), same as the reference app.
            final items = controller.library.take(_LibraryCard._previewCount).toList();
            final added = controller.pets.toSet();
            return GridView.builder(
              key: ValueKey(controller.tab.value),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10.h,
                crossAxisSpacing: 10.w,
              ),
              itemBuilder: (_, i) => ItemCard(
                item: items[i],
                staticPetPreview: true,
                showFavorite: false,
                padding: 8,
                selected: added.contains(items[i].id),
                onTap: () => controller.add(items[i]),
              ).animate().fadeIn(duration: AppMotion.fast, delay: (30 * i).ms),
            );
          }),
        ],
      ),
    );
  }
}
