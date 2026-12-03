import 'package:flutter/material.dart';

import 'analytics_events.dart';
import 'analytics_service.dart';
import 'crashlytics_service.dart';

/// Fires `BT_<SCREEN>_OPEN` / `_CLOSE` for every route pushed or popped by GetX
/// (it uses a plain Navigator underneath), including unnamed dialogs and
/// bottom sheets (`<PARENT>_DLG` / `<PARENT>_SHT`). Also keeps [current] — the
/// screen name tap events are attributed to — and leaves a Crashlytics breadcrumb.
///
/// The `/main` shell hosts three tabs; [setTab] swaps its name to HOME / CUSTOMIZE / SETTING.
class ScreenAnalyticsObserver extends NavigatorObserver {
  static final List<_Entry> _stack = [];
  static String? _tab;

  /// Name of the screen the user is on right now (route path style, e.g. `/editor`).
  static String get current => _stack.isEmpty ? '/splash' : _display(_stack.last);

  static String _display(_Entry e) => e.route.settings.name == '/main' && _tab != null ? _tab! : e.name;

  /// Tab inside `/main`. Logs close of the old tab and open of the new one when `/main` is on top.
  static void setTab(String? tab) {
    final old = _tab;
    _tab = tab;
    if (_stack.isNotEmpty && _stack.last.route.settings.name == '/main' && old != tab) {
      if (old != null) AnalyticsService.logEvent(AnalyticsEvents.screenClose(old));
      if (tab != null) _opened(tab);
    }
  }

  static String _nameOf(Route<dynamic> route) {
    final name = route.settings.name;
    if (name == '/main' && _tab != null) return _tab!;
    if (name != null && name.isNotEmpty) return name;
    final parent = _stack.isEmpty ? 'app' : _stack.last.name;
    final kind = route is PopupRoute ? (route.runtimeType.toString().contains('Sheet') ? 'SHT' : 'DLG') : 'PAGE';
    return '${AnalyticsEvents.screenBase(parent)}_$kind';
  }

  static void _opened(String name) {
    AnalyticsService.logEvent(AnalyticsEvents.screenOpen(name));
    CrashlyticsService.log('screen: $name');
  }

  void _push(Route<dynamic> route) {
    if (route is! PageRoute && route is! PopupRoute) return;
    final name = _nameOf(route);
    _stack.add(_Entry(route, name));
    _opened(name);
  }

  void _pop(Route<dynamic> route, {bool reopenPrevious = false}) {
    final i = _stack.lastIndexWhere((e) => e.route == route);
    if (i < 0) return;
    final entry = _stack.removeAt(i);
    AnalyticsService.logEvent(AnalyticsEvents.screenClose(_display(entry)));
    if (reopenPrevious && _stack.isNotEmpty) CrashlyticsService.log('screen: ${_stack.last.name}');
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _push(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _pop(route, reopenPrevious: true);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _pop(oldRoute);
    if (newRoute != null) _push(newRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _pop(route);
}

class _Entry {
  _Entry(this.route, this.name);
  final Route<dynamic> route;
  final String name;
}
