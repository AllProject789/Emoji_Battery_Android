import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:battery_customize/app/Widgets/ad_loading_dialog.dart';
import 'package:battery_customize/app/data/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:battery_customize/app/theme/app_icons.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() {
    hideAdLoadingDialog();
    Get.reset();
  });

  Future<void> open(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => RepaintBoundary(
          key: const ValueKey('loading-capture'),
          child: GetMaterialApp(
            debugShowCheckedModeBanner: false,
            home: home,
            getPages: [
              GetPage(
                name: '/next',
                page: () => const Scaffold(body: Text('Destination')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('loader stays mounted until ad close, blocks background scrolling, then navigates', (tester) async {
    final closeAd = Completer<void>();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await open(
      tester,
      Scaffold(
        body: ListView(
          controller: scroll,
          children: List.generate(40, (i) => SizedBox(height: 80, child: Text('Row $i'))),
        ),
      ),
    );
    final flow = () async {
      await runWithAdLoadingDialog(() => closeAd.future);
      Get.toNamed('/next');
    }();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(AppStrings.loadingAds), findsOneWidget);
    await tester.drag(find.text(AppStrings.loadingAds), const Offset(0, -200));
    await tester.pump(const Duration(milliseconds: 500));
    expect(scroll.offset, 0);
    expect(find.text(AppStrings.loadingAds), findsOneWidget);
    expect(find.text('Destination'), findsNothing);
    closeAd.complete();
    await flow;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(AppStrings.loadingAds), findsNothing);
    expect(find.text('Destination'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('load/show errors remove the loader without leaving a blocking route', (tester) async {
    await open(tester, const Scaffold(body: Text('Home')));
    final flow = runWithAdLoadingDialog<void>(() async => throw StateError('failed'));
    final check = expectLater(flow, throwsStateError);
    await tester.pump();
    await check;
    await tester.pump();
    expect(find.text(AppStrings.loadingAds), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('loader cleanup removes only its own route', (tester) async {
    await open(tester, const Scaffold(body: Text('Home')));
    showAdLoadingDialog();
    await tester.pump();
    Get.dialog(const Center(child: Text('Other dialog')));
    await tester.pump();
    hideAdLoadingDialog();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Other dialog'), findsOneWidget);
    expect(find.text(AppStrings.loadingAds), findsNothing);
    Get.back<void>();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('animated artwork renders and reduced motion freezes both animations', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    if (const bool.fromEnvironment('CAPTURE_AD_LOADING')) {
      final fonts = FontLoader('Baloo2')..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'));
      await fonts.load();
    }
    await open(tester, const Scaffold(body: Text('Home')));
    showAdLoadingDialog();
    await tester.pump();
    await tester.runAsync(() async {
      final context = tester.element(find.text(AppStrings.loadingAds));
      await precacheImage(const AssetImage(AppIcons.adLoadingBackground), context);
      await precacheImage(const AssetImage(AppIcons.adLoadingMascot), context);
    });
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Lottie), findsOneWidget);
    expect(find.text(AppStrings.adLoadingCuteness), findsOneWidget);
    expect(tester.takeException(), isNull);
    final loader = tester.widget<Lottie>(find.byType(Lottie));
    expect(loader.controller!.isAnimating, isTrue);
    final float = tester.widget<AnimatedBuilder>(find.byType(AnimatedBuilder).last).animation as AnimationController;
    expect(float.isAnimating, isTrue);
    if (const bool.fromEnvironment('CAPTURE_AD_LOADING')) {
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('loading-capture')));
        final shot = await boundary.toImage(pixelRatio: 2);
        final data = await shot.toByteData(format: ui.ImageByteFormat.png);
        await File('tools/verification/ad-loading-implemented.png').writeAsBytes(data!.buffer.asUint8List());
        shot.dispose();
      });
    }
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    expect(loader.controller!.isAnimating, isFalse);
    expect(float.isAnimating, isFalse);
    hideAdLoadingDialog();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('short screen with large text keeps custom label visible and blocks back', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, const Scaffold(body: Text('Home')));
    showAdLoadingDialog(label: 'Custom loading label');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Custom loading label').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Custom loading label'), findsOneWidget);
    hideAdLoadingDialog();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
