import 'dart:async';

import 'package:flutter/foundation.dart';

/// Caches the RevenueCat offering per placement id so the paywall opens instantly, and lets a tap that arrives
/// while a fetch is still running wait for it (with a timeout). Generic over the offering type so tests can use
/// plain values; it never talks to the SDK itself ([fetch] does) and never throws.
class PaywallPreloader<T extends Object> {
  PaywallPreloader({required this.fetch, this.timeout = const Duration(seconds: 8)});

  /// Returns the offering for a placement, or null when none/empty/error.
  final Future<T?> Function(String placement) fetch;
  final Duration timeout;

  final Map<String, T> _cache = {};
  final Map<String, Future<T?>> _inflight = {};
  int _generation = 0;

  T? cached(String placement) => _cache[placement];
  bool isLoading(String placement) => _inflight.containsKey(placement);

  /// Starts (or joins) the fetch for [placement]. A null result is not cached, so the next tap retries.
  Future<T?> load(String placement) {
    return _inflight.putIfAbsent(placement, () {
      final generation = _generation;
      return _run(placement, generation).whenComplete(() {
        if (generation == _generation) _inflight.remove(placement);
      });
    });
  }

  Future<T?> _run(String placement, int generation) async {
    try {
      final value = await fetch(placement).timeout(timeout);
      if (generation != _generation) return null;
      if (value != null) {
        _cache[placement] = value;
      } else {
        _cache.remove(placement);
      }
      debugPrint('[Paywall] preload: placement=$placement ${value == null ? 'empty' : 'ready'}');
      return value;
    } catch (e) {
      debugPrint('[Paywall] preload: placement=$placement failed: $e');
      return null;
    }
  }

  /// Warms several placements without waiting for them.
  void preload(Iterable<String> placements) {
    for (final p in placements) {
      unawaited(load(p));
    }
  }

  /// Offering for a tap: instant when cached (refreshed quietly for next time); otherwise [onWait] (show the
  /// loading card), wait for the in-flight/new fetch, then [onDone] (hide it) — also when it fails.
  Future<T?> obtain(String placement, {VoidCallback? onWait, VoidCallback? onDone}) async {
    final hit = _cache[placement];
    if (hit != null) {
      unawaited(load(placement));
      return hit;
    }
    onWait?.call();
    try {
      return await load(placement);
    } finally {
      onDone?.call();
    }
  }

  /// Language changes invalidate both cached offerings and pending results from the previous language.
  void clear() {
    _generation++;
    _cache.clear();
    _inflight.clear();
  }
}
