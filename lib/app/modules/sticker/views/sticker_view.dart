import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/sticker_strings.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../editor/views/widgets/editor_widgets.dart';
import '../controllers/sticker_controller.dart';
import 'widgets/adjust_sheet.dart';
import 'widgets/sticker_layer.dart';
import '../../../data/services/tap_analytics.dart';

/// Sticker screen (reference flow): stage at the top where stickers float at their real screen
/// position, Show Sticker switch, My Sticker n/5 tray (➖ remove, tap → Edit → Adjustment),
/// Add Sticker (tabs + row + View More), Cancel / Save, native ad.
class StickerView extends GetView<StickerController> {
  const StickerView({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GradientScaffold(
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: controller.scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 28.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Empty stage: the sticker layer (above the scaffold) draws here at real screen coordinates.
                      SizedBox(height: 190.h),
                      _ShowStickerRow(controller: controller),
                      SizedBox(height: 14.h),
                      _MyStickerCard(controller: controller),
                      SizedBox(height: 14.h),
                      _AddStickerCard(controller: controller),
                      SizedBox(height: 18.h),
                      Row(
                        children: [
                          Expanded(
                            child: AppOutlinedButton(title: StickerStrings.cancel, onPressed: Get.back),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: AppGradientButton(title: StickerStrings.save, onPressed: controller.save),
                          ),
                        ],
                      ),
                    ].animate(interval: AppMotion.stagger).fadeIn(duration: AppMotion.medium).slideY(begin: 0.1),
                  ),
                ),
              ),
              // Dedicated collapsible native: compact shimmer → expanded media → user-collapsed row.
              NativeAdCard(
                margin: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
                placement: AdKey.nativeStickerExpanded,
                height: 96,
                cacheNextOnLeave: false,
              ),
            ],
          ),
        ),
        // Draft stickers at their real position (native overlay hides its copies while this screen is open).
        Positioned.fill(
          child: IgnorePointer(
            child: Obx(
              () => AnimatedOpacity(
                duration: AppMotion.fast,
                opacity: controller.enabled ? 1 : 0,
                child: StickerLayer(stickers: controller.stickers, selected: controller.selected.value),
              ),
            ),
          ),
        ),
        // Fixed back button (top-left, below the status bar). Drawn last so it stays tappable.
        Positioned(
          top: MediaQuery.paddingOf(context).top + 4.h,
          left: 6.w,
          child: IconButton(
            onPressed: Get.back,
            icon: TrackTap(
              'back',
              child: Icon(Icons.arrow_back_ios_new_rounded, size: 22.r, color: AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShowStickerRow extends StatelessWidget {
  const _ShowStickerRow({required this.controller});
  final StickerController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(StickerStrings.showSticker, style: AppTextStyles.subtitle(fontSize: 17))),
        Obx(() => Switch(value: controller.enabled, onChanged: controller.setEnabled)),
      ],
    );
  }
}

class _MyStickerCard extends StatelessWidget {
  const _MyStickerCard({required this.controller});
  final StickerController controller;

  /// Fixed tray height (tile + Edit pill) so removing / selecting a sticker never resizes the card.
  static const _trayHeight = 100.0;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 14.h),
      child: Obx(() {
        final stickers = controller.stickers;
        final selected = controller.selected.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(StickerStrings.myStickers, style: AppTextStyles.title(fontSize: 18))),
                Text(
                  '${stickers.length}/${StickerPlacement.maxStickers}',
                  style: AppTextStyles.subtitle(fontSize: 16, color: AppColors.textSecondary),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            SizedBox(
              height: _trayHeight.h,
              child: stickers.isEmpty
                  ? Center(
                      child: Text(
                        StickerStrings.myStickersEmpty,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body(fontSize: 13),
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < stickers.length; i++)
                          if (MockCatalog.byId(stickers[i].id) case final item?)
                            Column(
                              children: [
                                _TrayTile(
                                  key: ValueKey('${stickers[i].id}_$i'),
                                  item: item,
                                  selected: i == selected,
                                  onTap: () => controller.select(i),
                                  onRemove: () => controller.remove(i),
                                ),
                                SizedBox(height: 6.h),
                                AnimatedOpacity(
                                  duration: AppMotion.fast,
                                  opacity: i == selected ? 1 : 0,
                                  child: IgnorePointer(
                                    ignoring: i != selected,
                                    child: SizedBox(
                                      width: _TrayTile.slot.r,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: SmallGradientPill(
                                          title: StickerStrings.edit,
                                          onPressed: showStickerAdjustSheet,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                      ],
                    ),
            ),
          ],
        );
      }),
    );
  }
}

/// My Sticker tile with the grey ➖ badge (removes the sticker from the screen).
/// The badge sits INSIDE this widget's bounds (Flutter only hit-tests inside a Stack's own size), and has a
/// larger invisible tap target than its 20r look.
class _TrayTile extends StatelessWidget {
  const _TrayTile({super.key, required this.item, required this.selected, required this.onTap, required this.onRemove});

  /// Tile art size and the full slot (tile + room for the badge on the top-right).
  static const tile = 50.0;
  static const slot = 58.0;

  final CatalogItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: slot.r,
      height: slot.r,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: TapEffect(
              onTap: onTap,
              child: AnimatedContainer(
                duration: AppMotion.fast,
                width: tile.r,
                height: tile.r,
                padding: EdgeInsets.all(5.r),
                decoration: BoxDecoration(
                  color: selected ? AppColors.surfaceTint : AppColors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.lilacStrong,
                    width: selected ? 2 : 1.5,
                  ),
                ),
                child: ItemThumb(item),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 32.r,
                height: 32.r,
                child: Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    width: 20.r,
                    height: 20.r,
                    decoration: BoxDecoration(
                      color: AppColors.textSecondary.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 1.5),
                    ),
                    child: Icon(Icons.remove_rounded, size: 14.r, color: AppColors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().scale(begin: const Offset(0.6, 0.6), curve: Curves.easeOutBack, duration: AppMotion.medium);
  }
}

class _AddStickerCard extends StatelessWidget {
  const _AddStickerCard({required this.controller});
  final StickerController controller;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(StickerStrings.addSticker, style: AppTextStyles.title(fontSize: 18))),
              ViewMorePill(onPressed: controller.openLibrary),
            ],
          ),
          SizedBox(height: 8.h),
          Obx(
            () => CategoryTabs(
              categories: controller.categories,
              selectedId: controller.tab.value,
              onSelect: controller.selectTab,
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            height: 76.r,
            child: Obx(() {
              final items = controller.library;
              return ListView.separated(
                key: ValueKey(controller.tab.value),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.hardEdge,
                itemCount: items.length,
                separatorBuilder: (_, _) => SizedBox(width: 10.w),
                itemBuilder: (_, i) => TapEffect(
                  onTap: () => controller.add(items[i]),
                  child: Container(
                    width: 76.r,
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: AppColors.lilacStrong, width: 1.5),
                    ),
                    child: ItemThumb(items[i]),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
