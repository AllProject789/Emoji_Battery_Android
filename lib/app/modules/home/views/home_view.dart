import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../data/ad_keys.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/home_strings.dart';
import '../../../data/pet_strings.dart';
import '../../../data/sticker_strings.dart';
import '../../../model/catalog_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../../sticker/views/widgets/sticker_card_art.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/remote_config_service.dart';
import '../../main/controllers/main_controller.dart';
import '../../main/widgets/enable_card.dart';
import '../controllers/home_controller.dart';
import '../widgets/feature_card_art.dart';

/// Home tab body (the shell provides background, header and nav).
/// One cache warm-up per drag (reset on ScrollStart); see `RemoteConfigService.homeReloadOnScroll`.
bool _warmedThisDrag = false;

/// Only the FIRST Home visit of the session preloads an ad on scroll. After leaving Home and coming back, slots load
/// when they come into view instead (no scroll warm-up).
bool get _firstHomeVisit => !Get.isRegistered<MainShellController>() || Get.find<MainShellController>().homeVisits <= 1;

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  static const _itemSize = 96.0;

  @override
  Widget build(BuildContext context) {
    final categories = controller.categories;
    // Enable card lives INSIDE the Home tab (fixed above the list), so it fades with the tab and never
    // changes the shell's layout → no blinking when switching tabs.
    final shell = Get.find<MainShellController>();
    final state = AppStateService.to;
    final content = Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 0),
          child: Obx(
            () => EnableCard(
              allowed: state.permissionGranted.value,
              on: state.overlayOn.value,
              onStart: shell.startService,
              onToggle: state.toggleOverlay,
            ),
          ),
        ),
        Obx(
          () => state.keepAliveCard.value && state.permissionGranted.value
              ? Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 0),
                  child: KeepAliveCard(onSetUp: state.openKeepAliveSettings, onClose: state.dismissKeepAlive),
                )
              : const SizedBox.shrink(),
        ),
        SizedBox(height: 8.h), // gap: scrolling content is clipped here, never touching the card
        Expanded(child: _scroll(categories)),
      ],
    );
    return content;
  }

  Widget _scroll(List<Category> categories) => ValueListenableBuilder<int>(
    valueListenable: RemoteConfigService.revision,
    builder: (_, _, _) => _scrollContent(categories),
  );

  Widget _scrollContent(List<Category> categories) {
    final remaining = categories.where((c) => c.id != 'trending').toList();
    final repeatAds = RemoteConfigService.homeRepeatedNativesEnabled;
    final reloadOnScroll = RemoteConfigService.homeReloadOnScroll;
    final interval = RemoteConfigService.homeNativeRowInterval;
    // Few sections → plain Column so the entrance stagger plays once (not on every scroll).
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) return false;
        if (notification is ScrollStartNotification) {
          _warmedThisDrag = false; // a new drag may warm the cache once
        } else if (notification is ScrollUpdateNotification &&
            reloadOnScroll &&
            _firstHomeVisit &&
            repeatAds &&
            remaining.length >= interval &&
            !_warmedThisDrag &&
            notification.dragDetails != null &&
            (notification.scrollDelta ?? 0) > 0) {
          // reloadOnScrollHome: scrolling FORWARD requests one native into the shared cache. It is not shown by itself;
          // a visible slot (or the next tab) takes it from the cache. Scrolling back never requests anything.
          // refillNative already skips cached/in-flight ads, including loads from other matching placements.
          _warmedThisDrag = true;
          AdService.maybe?.refillNative(AdKey.nativeHome);
        }
        return false;
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: 24.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children:
              [
                    // Feature row (reference): Sticker · Dynamic Island · Pet On Screen.
                    RepaintBoundary(child: _FeatureRow(controller: controller)),
                    // Trending's own bottom gap is 4.h shorter: its cards' list already has 8.h of inner padding, so the
                    // visible gap above the native (measured on a 720x1600 phone: 44 px) now equals the 36 px below it.
                    for (final c in categories.where((c) => c.id == 'trending')) _categorySection(c, bottomGap: 14.h),
                    // Native follows Trending; both retain their existing margins and sizes.
                    RepaintBoundary(
                      child: NativeAdCard(
                        placement: AdKey.nativeHome,
                        refreshOnTab: MainShellController.tabRefresh(0),
                        // reloadOnScrollHome: once seen/attempted, scrolling back never asks again (tab return still does).
                        loadOnce: reloadOnScroll,
                        height: 124,
                        margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 18.h),
                      ),
                    ),
                    for (var i = 0; i < remaining.length; i++) ...[
                      _categorySection(remaining[i]),
                      if (repeatAds && (i + 1) % interval == 0)
                        RepaintBoundary(
                          key: ValueKey('home_native_after_${remaining[i].id}'),
                          child: NativeAdCard(
                            placement: AdKey.nativeHome,
                            height: 124,
                            // Extra slots load only when scrolled into view; no leave-refill or off-screen tab reload.
                            cacheNextOnLeave: false,
                            // reloadOnScrollHome: one request per slot — scrolling back to it never reloads it. After a
                            // tab return it drops its old ad and loads a new one when it is next on screen.
                            loadOnce: reloadOnScroll,
                            refreshOnTab: MainShellController.tabRefresh(0),
                            lazyTabRefresh: true,
                            margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 18.h),
                          ),
                        ),
                    ],
                  ]
                  .animate(interval: AppMotion.stagger * 1.5)
                  .fadeIn(duration: AppMotion.medium)
                  .slideY(begin: 0.12, curve: Curves.easeOutCubic),
        ),
      ),
    );
  }

  /// Each row is its own repaint layer: Home is a SingleChildScrollView + Column (not a lazy list), so without this
  /// every scroll frame re-records the paint commands of ALL rows (cards, soft shadows, pills), not just the visible ones.
  Widget _categorySection(Category category, {double? bottomGap}) => RepaintBoundary(
    child: _Section(
      category: category,
      bottomGap: bottomGap,
      items: controller.batteriesByCategory[category.id]!,
      itemSize: _itemSize,
      onViewMore: () => controller.openCategory(category.id),
      onTap: controller.openItem,
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.category,
    required this.items,
    required this.itemSize,
    required this.onViewMore,
    required this.onTap,
    this.bottomGap,
  });

  /// Space under the row; defaults to 18.h.
  final double? bottomGap;
  final Category category;
  final List<CatalogItem> items;
  final double itemSize;
  final VoidCallback onViewMore;
  final ValueChanged<CatalogItem> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap ?? 18.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: SectionHeader(title: category.displayTitle, onViewMore: onViewMore),
          ),
          SizedBox(height: 8.h),
          SizedBox(
            // Room for the card + its soft shadow.
            height: itemSize.r + 12.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              // The list spans the full screen width, so only the top/bottom clip matters:
              // don't let it cut the cards' soft shadow into a hard band.
              clipBehavior: Clip.none,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
              itemCount: items.length,
              separatorBuilder: (_, _) => SizedBox(width: 12.w),
              itemBuilder: (_, i) => ItemCard(
                item: items[i],
                size: itemSize,
                padding: 2,
                borderColor: AppColors.lilacStrong,
                borderWidth: 2.r,
                showLock: false,
                onTap: () => onTap(items[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Home first row (reference feature carousel): Sticker · Dynamic Island · Pet On Screen · Customize.
class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.controller});
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final cards = [
      (StickerStrings.homeCard, AppIcons.featureSticker, const StickerCardArt(), controller.openStickers),
      (HomeStrings.dynamicIsland, AppIcons.featureIsland, const IslandCardArt(), controller.openDynamicIsland),
      (PetStrings.homeCard, AppIcons.featurePet, const PetCardArt(), controller.openPet),
      (HomeStrings.customize, AppIcons.featureCustomize, const SizedBox.shrink(), controller.openEditor),
    ];
    return SizedBox(
      height: 170.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 22.h),
        itemCount: cards.length,
        separatorBuilder: (_, _) => SizedBox(width: 10.w),
        itemBuilder: (_, i) =>
            _FeatureCard(title: cards[i].$1, image: cards[i].$2, fallback: cards[i].$3, onTap: cards[i].$4),
      ),
    );
  }
}

/// Full-bleed illustrated card; title + pink round › chip over a soft white fade at the bottom.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.title, required this.image, required this.fallback, required this.onTap});

  final String title;
  final String image;
  final Widget fallback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.md.r);
    return TapEffect(
      onTap: onTap,
      scale: 0.96,
      child: Container(
        width: 136.w,
        decoration: BoxDecoration(borderRadius: radius, boxShadow: AppShadows.soft),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: AppColors.white, width: 2),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(
                image,
                fit: BoxFit.cover,
                fallback: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFF0F8), Color(0xFFEBDDFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Padding(padding: EdgeInsets.fromLTRB(10.w, 10.h, 10.w, 40.h), child: fallback),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(10.w, 18.h, 8.w, 8.h),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.white.withValues(alpha: 0), AppColors.white.withValues(alpha: 0.92)],
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.subtitle(fontSize: 12),
                        ),
                      ),
                      Container(
                        width: 20.r,
                        height: 20.r,
                        decoration: const BoxDecoration(gradient: AppGradients.brand, shape: BoxShape.circle),
                        child: Icon(Icons.chevron_right_rounded, size: 15.r, color: AppColors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
