import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart';

import '../data/services/storage_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

/// Decorative cue in the scroll gutter. It never intercepts taps or covers the sticky action.
class ScrollDownHint extends StatefulWidget {
  const ScrollDownHint({super.key, required this.child});
  final Widget child;

  @override
  State<ScrollDownHint> createState() => _ScrollDownHintState();
}

class _ScrollDownHintState extends State<ScrollDownHint> {
  bool _moreBelow = false;
  bool _seen = StorageService.scrollHintSeen;

  /// The user scrolled by hand: never show the hand again (persisted).
  void _dismissForever() {
    if (_seen) return;
    StorageService.setScrollHintSeen();
    setState(() => _seen = true);
  }

  void _update(ScrollMetrics metrics) {
    final more = metrics.axis == Axis.vertical && metrics.extentAfter > 8;
    if (more != _moreBelow) setState(() => _moreBelow = more);
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (notification) {
      if (notification.depth == 0) _update(notification.metrics);
      return false;
    },
    child: NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0) {
          _update(notification.metrics);
          if (notification is ScrollStartNotification && notification.dragDetails != null) _dismissForever();
        }
        return false;
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_moreBelow && !_seen)
            Positioned(
              right: 6.w,
              bottom: 8.h,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Lottie.asset(
                    AppIcons.scrollHandLottie,
                    key: const ValueKey('scroll_down_hint'),
                    width: 72.r,
                    height: 72.r,
                    delegates: LottieDelegates(
                      values: [
                        ValueDelegate.color(const ['**'], value: AppColors.primary),
                        ValueDelegate.strokeColor(const ['**'], value: AppColors.primary),
                      ],
                    ),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Icon(Icons.swipe_up_rounded, size: 40.r, color: AppColors.primary),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
