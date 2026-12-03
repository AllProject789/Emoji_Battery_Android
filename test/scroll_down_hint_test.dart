import 'package:battery_customize/app/Widgets/preview_apply_screen.dart';
import 'package:battery_customize/app/Widgets/scroll_down_hint.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
  });
  testWidgets('Hand disappears after a manual scroll and stays gone next time', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    Future<void> open() async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            home: PreviewApplyScreen(
              title: 'Battery Troll',
              preview: const SizedBox(height: 60),
              showScrollHint: true,
              onApply: () {},
              children: const [SizedBox(height: 1400)],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    final hint = find.byKey(const ValueKey('scroll_down_hint'));
    await open();
    expect(hint, findsOneWidget);
    await tester.drag(find.byType(Scrollable), const Offset(0, -80));
    await tester.pump(const Duration(seconds: 1));
    await tester.drag(find.byType(Scrollable), const Offset(0, 300));
    await tester.pump(const Duration(seconds: 1));
    expect(hint, findsNothing);
    expect(StorageService.scrollHintSeen, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await open();
    expect(hint, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
  for (final height in [640.0, 800.0]) {
    testWidgets('Scroll cue appears for hidden content, hides at bottom, returns when scrolling back ($height)', (
      tester,
    ) async {
      tester.view.physicalSize = Size(360, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            home: PreviewApplyScreen(
              title: 'Battery Troll',
              preview: const SizedBox(height: 60),
              showScrollHint: true,
              onApply: () {},
              children: const [SizedBox(height: 1400)],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 400));
      final hint = find.byKey(const ValueKey('scroll_down_hint'));
      expect(hint, findsOneWidget);
      expect(find.byType(ScrollDownHint), findsOneWidget);
      final ignore = tester.widget<IgnorePointer>(find.ancestor(of: hint, matching: find.byType(IgnorePointer)).first);
      expect(ignore.ignoring, isTrue);
      final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      expect(hint, findsNothing);
      position.jumpTo(0);
      await tester.pump();
      expect(hint, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
  testWidgets('No cue for fitting content or editors that do not opt in', (tester) async {
    for (final enabled in [true, false]) {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            home: PreviewApplyScreen(
              title: 'Editor',
              preview: const SizedBox(height: 30),
              showScrollHint: enabled,
              onApply: () {},
              children: [SizedBox(height: enabled ? 30 : 1400)],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('scroll_down_hint')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
}
