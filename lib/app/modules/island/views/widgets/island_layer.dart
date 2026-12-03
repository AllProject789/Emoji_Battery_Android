import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../Widgets/app_image.dart';
import '../../../../data/island_strings.dart';
import '../../../../data/mock_catalog.dart';
import '../../../../model/catalog_item.dart';
import '../../../../model/status_bar_config.dart';
import '../../../../theme/app_colors.dart';

/// Island geometry in dp — mirrored by the native IslandOverlayView, keep them in sync.
class IslandGeometry {
  IslandGeometry._();
  static const width = 130.0;
  static const height = 34.0;
  static const top = 6.0;
  static const chargingWidth = 210.0;
  static const pendantSize = 56.0;
  static const pendantGap = 2.0;
}

/// Draws the draft island + pendant at its real screen position (laid out over the full screen,
/// raw dp — not ScreenUtil — so it lines up with the native overlay).
class IslandLayer extends StatelessWidget {
  const IslandLayer({super.key, required this.config, this.charging = false, this.level = 0.7});

  final StatusBarConfig config;
  final bool charging;
  final double level;

  @override
  Widget build(BuildContext context) {
    final c = config;
    final s = c.islandScale;
    final h = IslandGeometry.height * s;
    final w = (charging ? IslandGeometry.chargingWidth : IslandGeometry.width) * s;
    final pendant = c.islandShowPendant && c.islandPendantId != null ? MockCatalog.byId(c.islandPendantId!) : null;
    final showPill = c.islandResident || charging;
    return LayoutBuilder(
      builder: (_, box) {
        final cx = box.maxWidth / 2 + c.islandOffsetX;
        final top = IslandGeometry.top + c.islandOffsetY;
        final ps = IslandGeometry.pendantSize * s;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (showPill)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                left: cx - w / 2,
                top: top,
                width: w,
                height: h,
                child: _Pill(config: c, height: h, charging: charging, level: level),
              ),
            if (pendant != null && c.islandResident)
              Positioned(
                left: cx - ps / 2,
                top: top + h + IslandGeometry.pendantGap,
                width: ps,
                height: ps,
                child: ItemThumb(pendant)
                    .animate(onPlay: (a) => a.repeat(reverse: true))
                    .rotate(
                      begin: -0.017,
                      end: 0.017,
                      alignment: Alignment.topCenter,
                      duration: 800.ms,
                      curve: Curves.easeInOut,
                    ),
              ),
          ],
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.config, required this.height, required this.charging, required this.level});
  final StatusBarConfig config;
  final double height;
  final bool charging;
  final double level;

  @override
  Widget build(BuildContext context) {
    final art = height * 0.7;
    Widget side(String? id) {
      final CatalogItem? it = id == null ? null : MockCatalog.byId(id);
      return SizedBox(width: art, height: art, child: it == null ? null : ItemThumb(it));
    }

    final text = TextStyle(color: AppColors.white, fontSize: height * 0.4, fontWeight: FontWeight.w700);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: height * 0.28),
      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(height / 2)),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: charging
            ? Row(
                key: const ValueKey('charging'),
                children: [
                  Icon(Icons.bolt_rounded, color: AppColors.white, size: height * 0.55),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(IslandStrings.charging, style: text, maxLines: 1, overflow: TextOverflow.clip),
                  ),
                  Text('${(level * 100).round()}%', style: text),
                  const SizedBox(width: 4),
                  _MiniBattery(level: level, height: height * 0.42),
                ],
              )
            : Row(
                key: const ValueKey('resident'),
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [side(config.islandLeftId), side(config.islandRightId)],
              ),
      ),
    );
  }
}

class _MiniBattery extends StatelessWidget {
  const _MiniBattery({required this.level, required this.height});
  final double level;
  final double height;

  @override
  Widget build(BuildContext context) {
    final w = height * 2;
    return Container(
      width: w,
      height: height,
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.white.withValues(alpha: 0.8), width: 1.2),
        borderRadius: BorderRadius.circular(height * 0.3),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: level.clamp(0.05, 1),
        child: Container(
          decoration: BoxDecoration(color: const Color(0xFF34C759), borderRadius: BorderRadius.circular(height * 0.2)),
        ),
      ),
    );
  }
}
