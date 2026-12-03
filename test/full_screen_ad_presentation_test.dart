import 'dart:async';

import 'package:battery_customize/app/data/services/full_screen_ad_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final events = <String>[];

  setUp(() {
    events.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setEnabledSystemUIMode') events.add(call.arguments as String);
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  test('interstitial hides system bars before showing and restores only after dismissal', () async {
    final closed = Completer<void>();
    final shown = Completer<void>();
    final presentation = presentFullScreenAd(
      immersive: true,
      show: () async {
        events.add('show');
        shown.complete();
      },
      closed: closed.future,
    );
    await shown.future;
    expect(events, ['SystemUiMode.immersive', 'show']);
    closed.complete();
    await presentation;
    expect(events.last, 'SystemUiMode.edgeToEdge');
  });

  test('failed presentation restores system bars', () async {
    await expectLater(
      presentFullScreenAd(
        immersive: true,
        show: () async => throw PlatformException(code: 'show_failed'),
        closed: Future<void>.value(),
      ),
      throwsA(isA<PlatformException>()),
    );
    expect(events, ['SystemUiMode.immersive', 'SystemUiMode.edgeToEdge']);
  });

  test('explicit non-immersive presentation restores edge-to-edge', () async {
    await presentFullScreenAd(show: () async => events.add('show'), closed: Future<void>.value());
    expect(events, ['SystemUiMode.edgeToEdge', 'show', 'SystemUiMode.edgeToEdge']);
  });
}
