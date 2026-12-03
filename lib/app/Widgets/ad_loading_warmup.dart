import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart';

import '../theme/app_icons.dart';

/// Match the dialog's AppImage decode size: a raw AssetImage would miss the
/// resized image cache entry used by AppImage on the first ad-loading frame.
class AdLoadingAssets {
  AdLoadingAssets._();

  static LottieComposition? _loader;
  static LottieComposition? get loader => _loader;

  static ImageProvider<Object> mascot(BuildContext context) => ResizeImage.resizeIfNeeded(
    (278.w * MediaQuery.devicePixelRatioOf(context)).ceil(),
    null,
    const AssetImage(AppIcons.adLoadingMascot),
  );
}

/// Prepare the loader after the app's first frame, while Splash is showing.
/// Keep just these two decoded images live so catalog browsing/memory pressure
/// cannot evict them and reintroduce the cold first-open pop-in.
/// This never waits in the startup, ad-request or navigation path.
class AdLoadingWarmup extends StatefulWidget {
  const AdLoadingWarmup({super.key, required this.child});

  final Widget child;

  @override
  State<AdLoadingWarmup> createState() => _AdLoadingWarmupState();
}

class _AdLoadingWarmupState extends State<AdLoadingWarmup> {
  final _images = <(ImageStream, ImageStreamListener)>[];
  Object? _configuration;
  int _generation = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final configuration = (
      DefaultAssetBundle.of(context),
      MediaQuery.sizeOf(context),
      MediaQuery.devicePixelRatioOf(context),
      (278.w * MediaQuery.devicePixelRatioOf(context)).ceil(),
    );
    if (_configuration == configuration) return;
    _configuration = configuration;
    _releaseImages();
    final generation = ++_generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _generation) return;
      _pin(const AssetImage(AppIcons.adLoadingBackground));
      _pin(AdLoadingAssets.mascot(context));
      unawaited(_prepareLoader());
    });
  }

  void _pin(ImageProvider<Object> provider) {
    final stream = provider.resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener(
      (_, _) {},
      onError: (Object error, StackTrace? stack) => debugPrint('[AdLoading] Image warm-up failed: $error'),
    );
    _images.add((stream, listener));
    stream.addListener(listener);
  }

  Future<void> _prepareLoader() async {
    try {
      // Same provider as Splash/Lottie.asset, so its existing pending load is reused.
      final composition = await AssetLottie(AppIcons.splashLoaderLottie).load(context: context);
      if (mounted) AdLoadingAssets._loader = composition;
    } catch (error) {
      // The dialog retains its normal asset-loading fallback if preparation fails.
      debugPrint('[AdLoading] Lottie warm-up failed: $error');
    }
  }

  void _releaseImages() {
    for (final (stream, listener) in _images) {
      stream.removeListener(listener);
    }
    _images.clear();
  }

  @override
  void dispose() {
    _releaseImages();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
