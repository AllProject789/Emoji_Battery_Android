import 'dart:async';

/// Cancels in-flight loads immediately when their configuration becomes stale.
class AdLoadCancellation {
  final _callbacks = <void Function()>{};
  bool isCancelled = false;
  void add(void Function() callback) => isCancelled ? callback() : _callbacks.add(callback);
  void remove(void Function() callback) => _callbacks.remove(callback);
  void cancel() {
    isCancelled = true;
    final callbacks = _callbacks.toList();
    _callbacks.clear();
    for (final callback in callbacks) {
      callback();
    }
  }
}

/// Remote positions are one-based. Only selected tiers are attempted, in order.
/// Invalid positions, blank IDs and duplicate IDs are skipped; omitted tiers stay excluded.
List<String> orderAdUnitIds(List<String> ids, List<int> priority) {
  final ordered = <String>[];
  void add(String raw) {
    final id = raw.trim();
    if (id.isNotEmpty && !RegExp(r'^[0-3]$').hasMatch(id) && !ordered.contains(id)) ordered.add(id);
  }

  for (final position in priority) {
    if (position > 0 && position <= ids.length) add(ids[position - 1]);
  }
  return ordered;
}

/// A failed request advances to the next unit; success stops the chain.
/// All attempts share a bounded wait, including requests that never callback.
Future<T?> loadAdWaterfall<T>({
  required List<String> ids,
  required Future<T?> Function(String id, Duration timeout) load,
  required bool Function() isAllowed,
  void Function(T)? discard,
  Duration timeout = const Duration(seconds: 15),
}) async {
  final clock = Stopwatch()..start();
  for (var i = 0; i < ids.length; i++) {
    final remaining = timeout - clock.elapsed;
    if (!isAllowed() || remaining <= Duration.zero) return null;
    final attemptWait = Duration(microseconds: remaining.inMicroseconds ~/ (ids.length - i));
    final ad = await load(ids[i], attemptWait);
    if (ad != null) {
      if (isAllowed()) return ad;
      discard?.call(ad);
      return null;
    }
  }
  return null;
}

/// Turns SDK callbacks into one bounded attempt. Late successes are disposed,
/// so an expired request cannot populate a cache or appear on another screen.
Future<T?> requestAd<T>({
  required Future<void> Function(void Function(T) loaded, void Function() failed) start,
  required void Function(T) dispose,
  required Duration timeout,
  void Function()? abandon,
  AdLoadCancellation? cancellation,
}) async {
  final done = Completer<T?>();
  void fail() {
    if (done.isCompleted) return;
    done.complete(null);
    abandon?.call();
  }

  final timer = Timer(timeout, fail);
  cancellation?.add(fail);
  void loaded(T ad) {
    if (done.isCompleted) {
      dispose(ad);
    } else {
      done.complete(ad);
    }
  }

  try {
    // Do not await the bridge before starting the timeout countdown.
    if (!done.isCompleted) unawaited(start(loaded, fail).catchError((Object _) => fail()));
  } catch (_) {
    fail();
  }
  try {
    return await done.future;
  } finally {
    timer.cancel();
    cancellation?.remove(fail);
  }
}
