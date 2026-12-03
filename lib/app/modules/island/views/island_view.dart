import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../data/ad_keys.dart';
import '../../../data/services/ad_service.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/app_strings.dart';
import '../../../data/island_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../editor/views/widgets/editor_widgets.dart';
import '../controllers/island_controller.dart';
import 'island_sheets.dart';
import 'widgets/island_layer.dart';
import '../../../data/services/tap_analytics.dart';

/// Dynamic Island (reference): stage at the top where the draft island + pendant sit at their real
/// screen position, Setting / Island / Position buttons, enable switch + pendant library, sticky Apply.
class IslandView extends GetView<IslandController> {
  const IslandView({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GradientScaffold(
          body: Column(
            children: [
              // Fixed: back button over the island stage (the island itself is drawn above, at real coordinates).
              SizedBox(
                height: 150.h,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(top: 44.h, left: 6.w),
                    child: IconButton(
                      onPressed: Get.back,
                      icon: TrackTap(
                        'back',
                        child: Icon(Icons.arrow_back_ios_new_rounded, size: 22.r, color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: _TabButtons(controller: controller),
              ),
              SizedBox(height: 14.h),
              // Fills the rest: only the pendant grid inside scrolls.
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: _PendantCard(controller: controller),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 10.h),
                child: AppGradientButton(title: AppStrings.apply, onPressed: controller.apply),
              ),
              NativeAdCard(margin: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h), placement: AdKey.nativeIsland, height: 96),
            ],
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Obx(
              () => AnimatedOpacity(
                duration: AppMotion.fast,
                // Hidden when the native overlay draws the draft (it covers the app's top anyway).
                opacity: controller.nativePreview ? 0 : (controller.c.islandEnabled ? 1 : 0.25),
                child: IslandLayer(config: controller.c, charging: controller.previewCharging.value),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabButtons extends StatelessWidget {
  const _TabButtons({required this.controller});
  final IslandController controller;

  /// Setting / Island / Position share one counter: every `int_island_count`-th tap shows the interstitial first.
  Future<void> _open(Future<void> Function() sheet) async {
    await AdService.maybe?.showCountedInterstitial(AdKey.interstitialIsland);
    await sheet();
  }

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: TapEffect(
        onTap: onTap,
        child: Container(
          height: 44.h,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadii.sm.r),
            border: Border.all(color: AppColors.lilac, width: 1.5),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18.r, color: AppColors.textPrimary),
              SizedBox(width: 6.w),
              Text(label, style: AppTextStyles.subtitle(fontSize: 14)),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        button(Icons.tune_rounded, IslandStrings.tabSetting, () => _open(() => showIslandSettingSheet(controller))),
        SizedBox(width: 10.w),
        button(Icons.smartphone_rounded, IslandStrings.tabIsland, () => _open(() => showIslandTypesSheet(controller))),
        SizedBox(width: 10.w),
        button(
          Icons.open_with_rounded,
          IslandStrings.tabPosition,
          () => _open(() => showIslandPositionSheet(controller)),
        ),
      ],
    );
  }
}

class _PendantCard extends StatelessWidget {
  const _PendantCard({required this.controller});
  final IslandController controller;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.fromLTRB(14.w, 6.h, 14.w, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(IslandStrings.enable, style: AppTextStyles.subtitle(fontSize: 16))),
              Obx(() => Switch(value: controller.c.islandEnabled, onChanged: controller.setEnabled)),
            ],
          ),
          Divider(color: AppColors.lilac, height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(IslandStrings.pendant, style: AppTextStyles.title(fontSize: 17)),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(IslandStrings.pendantHint, style: AppTextStyles.caption(color: AppColors.textSecondary)),
              ),
            ],
          ),
          SizedBox(height: 8.h),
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
          Expanded(
            child: Obx(() {
              final items = controller.library;
              final selected = controller.c.islandPendantId;
              return GridView.builder(
                key: ValueKey(controller.tab.value),
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(bottom: 14.h),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10.h,
                  crossAxisSpacing: 10.w,
                ),
                itemBuilder: (_, i) => ItemCard(
                  item: items[i],
                  showFavorite: false,
                  padding: 8,
                  selected: items[i].id == selected,
                  onTap: () => controller.selectPendant(items[i]),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
