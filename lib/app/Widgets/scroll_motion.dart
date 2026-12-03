import 'dart:async';

import 'package:flutter/widgets.dart';

/// "A tab is being scrolled right now". Ambient, always-on animations (the floating bubbles, the looping View More
/// arrows) pause while this is true, so every scroll frame only pays for the scroll itself. They resume ~220 ms after
/// the last scroll update (a fling counts as scrolling until it settles).
///
/// It cannot get stuck: it is true only while scroll notifications keep arriving; a timer clears it.
class ScrollMotion {
  ScrollMotion._();

  static final ValueNotifier<bool> active = ValueNotifier<bool>(false);
  static const _quiet = Duration(milliseconds: 220);
  static final Stopwatch _since = Stopwatch()..start();
  static int _lastUpdateMs = 0;
  static Timer? _timer;

  /// Call from a NotificationListener above the tab content (vertical, depth 0 only).
  static bool onNotification(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollStartNotification || n is ScrollUpdateNotification || n is OverscrollNotification) {
      _lastUpdateMs = _since.elapsedMilliseconds;
      if (!active.value) active.value = true;
      _timer ??= Timer(_quiet, _check);
    }
    return false;
  }

  static void _check() {
    _timer = null;
    final idle = _since.elapsedMilliseconds - _lastUpdateMs;
    if (idle >= _quiet.inMilliseconds) {
      active.value = false;
    } else {
      _timer = Timer(Duration(milliseconds: _quiet.inMilliseconds - idle), _check);
    }
  }
}
