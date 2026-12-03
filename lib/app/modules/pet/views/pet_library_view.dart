import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../data/ad_keys.dart';
import '../../../data/pet_strings.dart';
import '../../../theme/app_colors.dart';
import '../../editor/views/widgets/editor_widgets.dart';
import '../controllers/pet_controller.dart';

/// "View More": every pet category, full grid, same tap-to-add/remove as the Get Your Pet
/// card's small preview grid — no separate confirm step, since it edits the same live draft.
/// Reuses the PetController already registered by `/pet` (still on the nav stack underneath),
/// so no binding of its own is needed.
class PetLibraryView extends GetView<PetController> {
  const PetLibraryView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          SimpleScreenHeader(title: PetStrings.addPet),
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
              final items = controller.library;
              final added = controller.pets.toSet();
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
                  staticPetPreview: true,
                  showFavorite: false,
                  padding: 8,
                  selected: added.contains(items[i].id),
                  onTap: () => controller.add(items[i]),
                ).animate().fadeIn(duration: AppMotion.fast, delay: (15 * i).ms),
              );
            }),
          ),
          NativeAdCard(margin: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 8.h), placement: AdKey.nativePetLib, height: 190),
        ],
      ),
    );
  }
}
