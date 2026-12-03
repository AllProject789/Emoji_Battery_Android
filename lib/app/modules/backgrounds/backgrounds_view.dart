import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../Widgets/app_image.dart';
import '../../Widgets/common_widgets.dart';
import '../../Widgets/native_ad_card.dart';
import '../../Widgets/simple_screen_header.dart';
import '../../Widgets/tap_effect.dart';
import '../../data/ad_keys.dart';
import '../../data/editor_strings.dart';
import '../../data/mock_catalog.dart';
import '../../data/services/ad_service.dart';
import '../../data/services/remote_config_service.dart';
import '../../model/catalog_item.dart';
import '../../theme/app_colors.dart';
import '../../data/services/tap_analytics.dart';

/// Theme → "See More": every background template as a simple list. Tapping a background returns its id immediately.
/// The current selection has a pink border. A native follows every configured number of templates.
/// args: `{'selectedId': 'bg_03'}` (optional). Returns the picked id (or null when closed with back).
class BackgroundsView extends StatefulWidget {
  const BackgroundsView({super.key});

  @override
  State<BackgroundsView> createState() => _BackgroundsViewState();
}

class _BackgroundsViewState extends State<BackgroundsView> {
  final List<CatalogItem> _items = MockCatalog.backgrounds;
  String? _selected;

  bool _warmedThisDrag = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    _selected = args is Map ? args['selectedId'] as String? : null;
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          SimpleScreenHeader(
            title: EditorStrings.backgroundsTitle,
            trailing: IconButton(
              onPressed: () => Get.back(result: _selected),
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
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: RemoteConfigService.revision,
              builder: (_, _, _) => _list(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list() {
    final interval = RemoteConfigService.backgroundsNativeRowInterval;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) return false;
        if (notification is ScrollStartNotification) {
          _warmedThisDrag = false;
        } else if (notification is ScrollUpdateNotification &&
            !_warmedThisDrag &&
            notification.dragDetails != null &&
            (notification.scrollDelta ?? 0) > 0 &&
            _items.length >= interval) {
          _warmedThisDrag = true;
          AdService.maybe?.refillNative(AdKey.nativeBackgrounds);
        }
        return false;
      },
      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 20.h),
        itemCount: _items.length + _items.length ~/ interval,
        itemBuilder: (_, i) {
          if ((i + 1) % (interval + 1) == 0) {
            return _BackgroundNativeSlot(key: ValueKey('background_native_after_${i - i ~/ (interval + 1)}'));
          }
          final itemIndex = i - i ~/ (interval + 1);
          final item = _items[itemIndex];
          return Padding(
            padding: EdgeInsets.only(top: itemIndex == 0 ? 0 : 12.h),
            child:
                _BackgroundRow(
                      key: ValueKey(item.id),
                      item: item,
                      selected: item.id == _selected,
                      onTap: () => Get.back(result: item.id),
                    )
                    .animate()
                    .fadeIn(delay: AppMotion.stagger * i.clamp(0, 8), duration: AppMotion.medium)
                    .slideY(begin: 0.1, curve: Curves.easeOutCubic),
          );
        },
      ),
    );
  }
}

class _BackgroundNativeSlot extends StatefulWidget {
  const _BackgroundNativeSlot({super.key});

  @override
  State<_BackgroundNativeSlot> createState() => _BackgroundNativeSlotState();
}

class _BackgroundNativeSlotState extends State<_BackgroundNativeSlot> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return NativeAdCard(
      placement: AdKey.nativeBackgrounds,
      height: 190,
      cacheNextOnLeave: false,
      loadOnce: true,
      margin: EdgeInsets.only(top: 12.h),
    );
  }
}

class _BackgroundRow extends StatelessWidget {
  const _BackgroundRow({super.key, required this.item, required this.selected, required this.onTap});
  final CatalogItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.md.r);
    return TapEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        height: 110.h,
        decoration: BoxDecoration(borderRadius: radius, boxShadow: AppShadows.soft),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: selected ? AppColors.secondary : AppColors.lilac, width: selected ? 3.r : 1.5.r),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(
                item.assetPath,
                fit: BoxFit.cover,
                fallback: const ColoredBox(color: AppColors.lilac),
              ),
              if (selected)
                Positioned(
                  top: 8.r,
                  right: 8.r,
                  child: Container(
                    padding: EdgeInsets.all(3.r),
                    decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
                    child: TrackTap(
                      'confirm',
                      child: Icon(Icons.check_rounded, size: 16.r, color: AppColors.white),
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
