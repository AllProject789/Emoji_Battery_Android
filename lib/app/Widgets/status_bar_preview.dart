import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../data/mock_catalog.dart';
import '../data/services/overlay_service.dart';
import '../model/catalog_item.dart';
import '../model/status_bar_config.dart';
import 'app_image.dart';
import 'battery_glyph.dart';

/// Live preview of the custom status bar for a [StatusBarConfig].
/// Shown at the top of the editor, troll, animation and notch screens.
///
/// Layout (matches target app): [time][ringer][emoji] ...... [wifi][signal][data][xx%][battery][⚡]
class StatusBarPreview extends StatefulWidget {
  const StatusBarPreview({
    super.key,
    required this.config,
    this.batteryLevel = 0.46,
    this.charging = true,
    this.radius = AppRadii.md,
  });

  final StatusBarConfig config;

  /// Real device level later (phase 2). 0..1
  final double batteryLevel;
  final bool charging;
  final double radius;

  @override
  State<StatusBarPreview> createState() => _StatusBarPreviewState();
}

class _StatusBarPreviewState extends State<StatusBarPreview> {
  late Timer _timer;
  StreamSubscription<String?>? _netSub;
  DateTime _now = DateTime.now();

  /// "Auto" → the real detected network type (null = Wi-Fi/offline → hidden).
  String? _dataLabel(StatusBarConfig c) => c.dataType == 'Auto' ? OverlayService.networkLabel.value : c.dataType;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      setState(() => _now = DateTime.now());
      OverlayService.refreshNetworkLabel();
    });
    _netSub = OverlayService.networkLabel.listen((_) {
      if (mounted) setState(() {});
    });
    OverlayService.refreshNetworkLabel();
  }

  @override
  void dispose() {
    _timer.cancel();
    _netSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.config;
    final battery = MockCatalog.byId(c.trollEnabled ? (c.trollTemplateId ?? c.batteryId) : c.batteryId);
    final emoji = c.emojiId == null ? null : MockCatalog.byId(c.emojiId!);
    final bg = c.backgroundId == null ? null : MockCatalog.byId(c.backgroundId!);
    final level = c.trollEnabled ? c.trollPercent / 100 : widget.batteryLevel;
    final percent = (level * 100).round();
    final h = c.heightDp.clamp(24, 56).toDouble();
    // Per-icon size (dp, capped to the bar) and colour from the icon screens.
    double sizeOf(StatusIcon i) => c.iconSizeOf(i).clamp(8, h).toDouble();
    // Follows the phone's 12/24-hour setting, like the native overlay.
    final is24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final hour = is24 ? _now.hour : (_now.hour % 12 == 0 ? 12 : _now.hour % 12);
    final time = '${is24 ? hour.toString().padLeft(2, '0') : hour}:${_now.minute.toString().padLeft(2, '0')}';
    final timeStyle = TextStyle(
      fontSize: sizeOf(StatusIcon.dateTime),
      fontWeight: c.dateStyle.weight,
      color: c.iconColorOf(StatusIcon.dateTime),
    );

    Widget icon(StatusIcon i, IconData data) => c.isIconVisible(i)
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(data, size: sizeOf(i), color: c.iconColorOf(i)),
          )
        : const SizedBox.shrink();

    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: Curves.easeOutCubic,
      height: h + 12,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        gradient: c.backgroundColor == null && bg == null ? AppGradients.sky : null,
        color: c.backgroundColor,
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (bg != null)
            Positioned.fill(
              child: AppImage(bg.assetPath, fit: BoxFit.cover, fallback: ItemThumb(bg)),
            ),
          // Notch / dynamic island
          if (c.notchEnabled)
            Align(
              alignment: Alignment.topCenter,
              child: _Notch(item: c.notchId == null ? null : MockCatalog.byId(c.notchId!), height: h * 0.7),
            ),
          // Fill the bar so the Row centers vertically (a bare Stack child sticks to the top).
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(left: c.leftMarginDp, right: c.rightMarginDp),
              // Left / right groups scale down instead of overflowing in narrow previews.
              child: Row(
                textDirection: TextDirection.ltr,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        textDirection: TextDirection.ltr,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (c.isIconVisible(StatusIcon.dateTime)) Text(time, style: timeStyle),
                          if (c.showDate)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Text(
                                c.dateFormat.format(_now),
                                style: timeStyle.copyWith(fontSize: timeStyle.fontSize! * 0.8),
                              ),
                            ),
                          icon(StatusIcon.ringer, Icons.notifications_off_rounded),
                          icon(StatusIcon.airplane, Icons.airplanemode_active_rounded),
                          if (emoji != null && c.isIconVisible(StatusIcon.emotion))
                            AnimatedSwitcher(
                              duration: AppMotion.medium,
                              transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                              child: SizedBox(
                                key: ValueKey(emoji.id),
                                width: c.emojiSizeDp.clamp(16, h),
                                height: c.emojiSizeDp.clamp(16, h),
                                child: ItemThumb(emoji),
                              ),
                            ),
                          if (c.animationEnabled && c.animationId != null && c.isIconVisible(StatusIcon.animation))
                            _Bouncy(
                              child: SizedBox(
                                width: c.animationSizeDp.clamp(16, h),
                                height: c.animationSizeDp.clamp(16, h),
                                child: ItemThumb(MockCatalog.byId(c.animationId!)!),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Flexible(
                    flex: 3,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        textDirection: TextDirection.ltr,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          icon(StatusIcon.hotspot, Icons.wifi_tethering_rounded),
                          icon(StatusIcon.wifi, Icons.wifi_rounded),
                          icon(StatusIcon.signal, Icons.signal_cellular_alt_rounded),
                          if (c.isIconVisible(StatusIcon.data) && _dataLabel(c) != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Text(
                                _dataLabel(c)!,
                                style: TextStyle(
                                  fontSize: sizeOf(StatusIcon.data) * 0.8,
                                  fontWeight: FontWeight.w900,
                                  color: c.iconColorOf(StatusIcon.data),
                                ),
                              ),
                            ),
                          if (c.showPercent)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: Text(
                                '$percent%',
                                style: TextStyle(fontSize: h * 0.4, fontWeight: FontWeight.w800, color: c.percentColor),
                              ),
                            ),
                          AnimatedSwitcher(
                            duration: AppMotion.medium,
                            transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                            child: _BarBattery(
                              key: ValueKey(battery?.id),
                              item: battery,
                              level: level,
                              barHeight: h,
                              sizeDp: c.batterySizeDp,
                            ),
                          ),
                          if (widget.charging && c.isIconVisible(StatusIcon.charge))
                            Icon(
                              Icons.bolt_rounded,
                              size: sizeOf(StatusIcon.charge),
                              color: c.iconColorOf(StatusIcon.charge),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch({required this.item, required this.height});
  final CatalogItem? item;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 3),
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(height)),
      child: Row(
        textDirection: TextDirection.ltr,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 18),
          if (item != null) SizedBox(width: height * 0.8, height: height * 0.8, child: ItemThumb(item!)),
          const SizedBox(width: 18),
        ],
      ),
    );
  }
}

/// Gentle looping bounce for the status-bar animation pet.
class _Bouncy extends StatefulWidget {
  const _Bouncy({required this.child});
  final Widget child;

  @override
  State<_Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<_Bouncy> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) =>
          Transform.translate(offset: Offset(0, -3 * Curves.easeInOut.transform(_c.value)), child: child),
      child: widget.child,
    );
  }
}

/// Battery in the bar, like the reference: the battery BODY is centred on the bar's middle line
/// and the character on top rises above it. Art box = 2:1 (same as battery PNGs), body centre at
/// 70% of its height. Only the visible middle of the art takes layout width. Mirrors native
/// `StatusBarOverlayView` (keep the numbers in sync).
class _BarBattery extends StatelessWidget {
  const _BarBattery({
    super.key,
    required this.item,
    required this.level,
    required this.barHeight,
    required this.sizeDp,
  });

  final CatalogItem? item;
  final double level;
  final double barHeight;
  final double sizeDp;

  @override
  Widget build(BuildContext context) {
    final k = (sizeDp / 40).clamp(0.6, 1.8);
    final artH = (barHeight * 0.75 * k).clamp(0, barHeight * 1.1).toDouble();
    final artW = artH * 2;
    final fallback = StatusBarBatteryArt(
      color: item?.color ?? AppColors.secondary,
      level: level,
      emoji: item?.fallbackEmoji,
    );
    return SizedBox(
      width: artW * 0.62,
      height: barHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -artW * 0.2,
            top: barHeight / 2 - artH * 0.7,
            width: artW,
            height: artH,
            child: item == null ? fallback : AppImage(item!.assetPath, fit: BoxFit.fill, fallback: fallback),
          ),
        ],
      ),
    );
  }
}
