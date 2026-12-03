import '../../../Widgets/native_ad_card.dart';
import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../data/sticker_strings.dart';
import '../../../theme/app_colors.dart';
import '../../editor/views/widgets/editor_widgets.dart';
import '../controllers/sticker_library_controller.dart';
import '../../../data/services/tap_analytics.dart';

/// View More: full sticker grid with category tabs; pick several, ✓ adds them to My Sticker.
class StickerLibraryView extends GetView<StickerLibraryController> {
  const StickerLibraryView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          SimpleScreenHeader(
            title: StickerStrings.libraryTitle,
            trailing: IconButton(
              onPressed: controller.confirm,
              icon: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) => AppGradients.brand.createShader(r),
                child: TrackTap(
                  'confirm',
                  child: Icon(Icons.check_rounded, size: 30.r, color: AppColors.white),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Obx(
              () => CategoryTabs(
                categories: controller.categories,
                selectedId: controller.tab.value,
                onSelect: controller.selectTab,
              ),
            ),
          ),
          SizedBox(height: 10.h),
          Expanded(
            child: Obx(() {
              final items = controller.items;
              final picked = controller.picked.toSet();
              return GridView.builder(
                key: ValueKey(controller.tab.value),
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 20.h),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12.h,
                  crossAxisSpacing: 12.w,
                ),
                itemBuilder: (_, i) => ItemCard(
                  item: items[i],
                  showFavorite: false,
                  showLock: false,
                  selected: picked.contains(items[i].id),
                  onTap: () => controller.toggle(items[i]),
                ),
              );
            }),
          ),
          NativeAdCard(
            margin: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 8.h),
            placement: AdKey.nativeStickerLib,
            height: 190,
            refreshOnSelection: controller.tab,
          ),
        ],
      ),
    );
  }
}
