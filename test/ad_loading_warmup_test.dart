import 'dart:async';

import 'package:battery_customize/app/Widgets/ad_loading_dialog.dart';
import 'package:battery_customize/app/Widgets/ad_loading_warmup.dart';
import 'package:battery_customize/app/data/app_strings.dart';
import 'package:battery_customize/app/theme/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

class _SlowAssets extends CachingAssetBundle {
  final release = Completer<void>();
  final reads = <String, int>{};

  @override
  Future<ByteData> load(String key) async {
    if ([AppIcons.adLoadingBackground, AppIcons.adLoadingMascot, AppIcons.splashLoaderLottie].contains(key)) {
      reads.update(key, (count) => count + 1, ifAbsent: () => 1);
      await release.future;
    }
    return rootBundle.load(key);
  }
}

Future<void> _decoded(ImageProvider<Object> provider, BuildContext context) async {
  final ready = Completer<void>();
  final stream = provider.resolve(createLocalImageConfiguration(context));
  final listener = ImageStreamListener((_, _) => ready.complete(), onError: ready.completeError);
  stream.addListener(listener);
  await ready.future;
  stream.removeListener(listener);
}

void main() {
  setUp(() {
    Get.testMode = true;
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Lottie.cache.clear();
  });

  tearDown(() {
    hideAdLoadingDialog();
    Get.reset();
  });

  testWidgets('cold assets warm before the tap and paint on the first dialog frame even after cache eviction', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final assets = _SlowAssets();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => DefaultAssetBundle(
          bundle: assets,
          child: GetMaterialApp(
            builder: (_, child) => AdLoadingWarmup(child: child!),
            home: const Scaffold(body: Text('Splash')),
          ),
        ),
      ),
    );
    await tester.pump();
    // Splash is responsive while asset IO is deliberately held pending.
    expect(find.text('Splash'), findsOneWidget);
    expect(find.text(AppStrings.loadingAds), findsNothing);
    await tester.runAsync(() async {
      // Flush manifest resolution; the three actual asset loads remain gated.
      await rootBundle.load('AssetManifest.bin');
    });
    expect(assets.reads[AppIcons.adLoadingBackground], 1);
    expect(assets.reads[AppIcons.adLoadingMascot], 1);
    expect(assets.reads[AppIcons.splashLoaderLottie], 1);
    final context = tester.element(find.byType(AdLoadingWarmup));
    assets.release.complete();
    await tester.runAsync(() async {
      await Future.wait([
        _decoded(const AssetImage(AppIcons.adLoadingBackground), context),
        _decoded(AdLoadingAssets.mascot(context), context),
        AssetLottie(AppIcons.splashLoaderLottie).load(context: context),
      ]);
    });
    await tester.pump();
    expect(AdLoadingAssets.loader, isNotNull);
    final cache = PaintingBinding.instance.imageCache;
    cache.clear(); // Simulates the ordinary cache losing decoded catalog entries.
    expect(cache.currentSize, 0);
    expect(cache.liveImageCount, 2);
    showAdLoadingDialog();
    await tester.pump(); // Exactly the first dialog frame: no 500 ms settle/precache.
    expect(find.text(AppStrings.loadingAds), findsOneWidget);
    expect(find.text(AppStrings.adLoadingCuteness), findsOneWidget);
    final images = tester.renderObjectList<RenderImage>(find.byType(RawImage)).toList();
    expect(images, hasLength(2));
    expect(images.every((image) => image.image != null), isTrue);
    expect(tester.widget<Lottie>(find.byType(Lottie)).composition, same(AdLoadingAssets.loader));
    expect(assets.reads[AppIcons.adLoadingMascot], 1);
    expect(assets.reads[AppIcons.adLoadingBackground], 1);
    expect(assets.reads[AppIcons.splashLoaderLottie], 1);
    hideAdLoadingDialog();
    await tester.pumpWidget(const SizedBox.shrink());
    expect(cache.liveImageCount, 0); // Root disposal releases both pinned streams.
    expect(tester.takeException(), isNull);
  });
}
