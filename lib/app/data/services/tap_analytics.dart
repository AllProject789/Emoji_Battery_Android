import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'analytics_events.dart';
import 'analytics_service.dart';
import 'screen_analytics_observer.dart';

/// Logs EVERY tap in the app as `BT_<SCREEN>_CLK_<LABEL>` without per-button code.
///
/// How: a global pointer listener spots a short, non-moving touch, hit-tests the
/// render tree at that point and finds the tappable (`GestureDetector`/`InkWell`/
/// buttons all build a [RenderSemanticsGestureHandler]). Then the LABEL is the
/// first available of:
///  1. an explicit `Semantics(identifier: 'bt:<label>')` on/around the control
///     (use it for icon-only buttons — see [trackLabel]);
///  2. the control's visible text mapped BACK to its English translation key, so the
///     name is the same in all 13 languages and only static UI copy can become a name;
///  3. `ITEM` (visible text is dynamic data such as a battery/pet name — the text goes
///     in the `txt` param) or `ICON` (no text; `pos` param holds a coarse grid cell).
///
/// Params sent with every tap: `screen`, `label`, `txt` (≤60 chars), `pos` (e.g. `r3c1`).
class TapAnalytics {
  TapAnalytics._();

  static const _idPrefix = 'bt:';
  static final Map<int, _Down> _downs = {};
  static DateTime _lastLogged = DateTime.fromMillisecondsSinceEpoch(0);
  static bool _installed = false;

  static void install() {
    if (_installed) return;
    _installed = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  /// Marker for icon-only controls: `Semantics(identifier: TapAnalytics.trackLabel('back'), child: …)`.
  static String trackLabel(String label) => '$_idPrefix$label';

  static void _onPointer(PointerEvent e) {
    if (e is PointerDownEvent) {
      _downs[e.pointer] = _Down(e.position, e.timeStamp);
    } else if (e is PointerCancelEvent) {
      _downs.remove(e.pointer);
    } else if (e is PointerUpEvent) {
      final d = _downs.remove(e.pointer);
      if (d == null) return;
      if ((e.position - d.position).distance > kTouchSlop) return;
      if (e.timeStamp - d.time > const Duration(milliseconds: 700)) return;
      try {
        _log(e.position, e.viewId);
      } catch (_) {}
    }
  }

  static void _log(Offset position, int viewId) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, position, viewId);
    final path = result.path.map((h) => h.target).whereType<RenderObject>().toList();
    final handlerAt = path.indexWhere(
      (o) => o is RenderSemanticsGestureHandler && (o.onTap != null || o.onLongPress != null),
    );
    if (handlerAt < 0) return; // not a tap on anything tappable (e.g. dead space)
    final handler = path[handlerAt];

    String? label;
    // Explicit marker: nearest descendant first, then a few ancestors.
    for (final i in [
      for (var i = handlerAt; i >= 0; i--) i,
      for (var i = handlerAt + 1; i < handlerAt + 6 && i < path.length; i++) i,
    ]) {
      final o = path[i];
      if (o is RenderSemanticsAnnotations) {
        final id = o.properties.identifier;
        if (id != null && id.startsWith(_idPrefix)) {
          label = id.substring(_idPrefix.length);
          break;
        }
      }
    }
    // Marker may also sit INSIDE the control (e.g. around its icon).
    label ??= _findMarker(handler, 0);

    final texts = <String>[];
    _collectText(handler, texts, 0);
    final raw = texts.join(' ').trim();
    final key = raw.isEmpty ? null : _englishKey(raw);

    String kind;
    if (label != null) {
      kind = label;
    } else if (key != null) {
      kind = key;
    } else if (raw.isNotEmpty) {
      kind = 'ITEM';
    } else {
      kind = 'ICON';
    }

    final now = DateTime.now();
    if (now.difference(_lastLogged) < const Duration(milliseconds: 120)) return; // double report guard
    _lastLogged = now;

    final screen = ScreenAnalyticsObserver.current;
    final size =
        WidgetsBinding.instance.platformDispatcher.views.first.physicalSize /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    final col = (position.dx / size.width * 3).floor().clamp(0, 2);
    final row = (position.dy / size.height * 8).floor().clamp(0, 7);
    AnalyticsService.logEvent(
      AnalyticsEvents.click(screen, kind),
      params: {
        'screen': screen,
        'label': kind,
        if (raw.isNotEmpty) 'txt': raw.length > 60 ? raw.substring(0, 60) : raw,
        'pos': 'r${row}c$col',
      },
    );
  }

  static String? _findMarker(RenderObject o, int depth) {
    if (depth > 8) return null;
    if (o is RenderSemanticsAnnotations) {
      final id = o.properties.identifier;
      if (id != null && id.startsWith(_idPrefix)) return id.substring(_idPrefix.length);
    }
    String? found;
    o.visitChildren((c) => found ??= _findMarker(c, depth + 1));
    return found;
  }

  static void _collectText(RenderObject o, List<String> out, int depth) {
    if (depth > 12 || out.length >= 4) return;
    if (o is RenderParagraph) {
      final t = o.text.toPlainText().trim();
      if (t.isNotEmpty) out.add(t);
      return;
    }
    o.visitChildren((c) => _collectText(c, out, depth + 1));
  }

  static String? _cacheLocale;
  static Map<String, String> _reverse = const {};

  /// Visible (translated) text → its English key, or null for dynamic text.
  static String? _englishKey(String text) {
    final locale = Get.locale?.languageCode ?? 'en';
    if (_cacheLocale != locale) {
      _cacheLocale = locale;
      final table = Get.translations[locale] ?? Get.translations['en'] ?? const <String, String>{};
      _reverse = {for (final e in table.entries) e.value: e.key};
    }
    if (_reverse.containsKey(text)) return _reverse[text];
    final en = Get.translations['en'];
    if (en != null && en.containsKey(text)) return text;
    return null;
  }
}

class _Down {
  _Down(this.position, this.time);
  final Offset position;
  final Duration time;
}

/// Names an icon-only control for tap analytics: wrap the control's icon (or the control).
/// The tap then logs as `BT_<SCREEN>_CLK_<LABEL>`, e.g. `BT_EDITOR_CLK_BACK`.
class TrackTap extends StatelessWidget {
  const TrackTap(this.label, {super.key, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(identifier: TapAnalytics.trackLabel(label), child: child);
}
