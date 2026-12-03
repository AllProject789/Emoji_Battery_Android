import 'dart:async';

import 'package:battery_customize/app/data/services/analytics_events.dart';
import 'package:battery_customize/app/data/services/paywall_preloader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('locale change drops old cache and pending results without removing the new request', () async {
    final oldFetch = Completer<String?>();
    final newFetch = Completer<String?>();
    var calls = 0;
    final preloader = PaywallPreloader<String>(fetch: (_) => ++calls == 1 ? oldFetch.future : newFetch.future);
    final old = preloader.load('settings');
    preloader.clear();
    final fresh = preloader.load('settings');
    oldFetch.complete('English');
    expect(await old, isNull);
    expect(preloader.cached('settings'), isNull);
    expect(preloader.isLoading('settings'), isTrue);
    newFetch.complete('Hindi');
    expect(await fresh, 'Hindi');
    expect(preloader.cached('settings'), 'Hindi');
    preloader.clear();
    expect(preloader.cached('settings'), isNull);
  });

  test('cached offering is returned instantly without showing the loading card', () async {
    var calls = 0;
    final p = PaywallPreloader<String>(fetch: (_) async => 'offering${++calls}');
    await p.load('settings');
    var waited = false;
    final got = await p.obtain('settings', onWait: () => waited = true);
    expect(got, 'offering1');
    expect(waited, isFalse);
  });

  test('a tap while loading waits behind the loading card and joins the in-flight fetch', () async {
    final gate = Completer<String?>();
    var calls = 0;
    final p = PaywallPreloader<String>(
      fetch: (_) {
        calls++;
        return gate.future;
      },
    );
    p.preload(['settings']);
    expect(p.isLoading('settings'), isTrue);
    final events = <String>[];
    final tap = p.obtain('settings', onWait: () => events.add('show'), onDone: () => events.add('hide'));
    gate.complete('o');
    expect(await tap, 'o');
    expect(events, ['show', 'hide']);
    expect(calls, 1);
  });

  test('empty offering, error and timeout all resolve to null, hide the card and are retried next tap', () async {
    var mode = 'empty';
    final p = PaywallPreloader<String>(
      timeout: const Duration(milliseconds: 50),
      fetch: (_) async {
        if (mode == 'throw') throw StateError('x');
        if (mode == 'hang') return Completer<String?>().future;
        return mode == 'ok' ? 'o' : null;
      },
    );
    for (final m in ['empty', 'throw', 'hang']) {
      mode = m;
      final events = <String>[];
      expect(await p.obtain('a', onWait: () => events.add('show'), onDone: () => events.add('hide')), isNull);
      expect(events, ['show', 'hide']);
    }
    mode = 'ok';
    expect(await p.obtain('a'), 'o');
  });

  test('paywall analytics names are BT_ prefixed and within 40 chars', () {
    for (final s in ['settings', 'header_crown', 'unlock_sheet']) {
      for (final n in [
        AnalyticsEvents.paywallOpen(s),
        AnalyticsEvents.paywallPurchased(s),
        AnalyticsEvents.paywallRestored(s),
        AnalyticsEvents.paywallClosed(s),
        AnalyticsEvents.paywallFailed(s),
      ]) {
        expect(n.startsWith('BT_PAYWALL_'), isTrue);
        expect(n.length <= 40, isTrue, reason: n);
      }
    }
  });
}
