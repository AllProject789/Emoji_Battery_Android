import 'dart:async';

import '../data/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_image.dart';
import 'ad_loading_warmup.dart';
import '../theme/app_text_styles.dart';

RawDialogRoute<void>? _loadingRoute;

/// Keep the loading screen mounted underneath the SDK ad, then remove it before the caller navigates.
Future<T> runWithAdLoadingDialog<T>(Future<T> Function() action) async {
  showAdLoadingDialog();
  try {
    await WidgetsBinding.instance.endOfFrame;
    return await action();
  } finally {
    hideAdLoadingDialog();
  }
}

/// Animated cloud mascot and Lottie sweep while a tap-triggered ad loads. Not dismissible.
void showAdLoadingDialog({String? label}) {
  if (_loadingRoute != null || Get.context == null) return;
  final route = RawDialogRoute<void>(
    pageBuilder: (_, _, _) => PopScope(canPop: false, child: _AdLoadingScreen(label: label)),
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    settings: const RouteSettings(name: '/ad-loading'),
  );
  _loadingRoute = route;
  unawaited(
    Navigator.of(Get.context!, rootNavigator: true).push<void>(route).whenComplete(() {
      if (identical(_loadingRoute, route)) _loadingRoute = null;
    }),
  );
}

class _AdLoadingScreen extends StatefulWidget {
  const _AdLoadingScreen({this.label});

  final String? label;

  @override
  State<_AdLoadingScreen> createState() => _AdLoadingScreenState();
}

class _AdLoadingScreenState extends State<_AdLoadingScreen> with TickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final AnimationController _loader = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context)) {
      _float.stop();
      _loader.stop();
    } else {
      if (!_float.isAnimating) _float.repeat(reverse: true);
      if (!_loader.isAnimating) _loader.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final composition = AdLoadingAssets.loader;
    return Material(
      color: AppColors.bgTop,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: AppImage(
              AppIcons.adLoadingBackground,
              fit: BoxFit.cover,
              fallback: const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.page)),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _float,
                              child: AppImage(
                                AppIcons.adLoadingMascot,
                                width: 278.w,
                                height: 278.h,
                                fallback: const SizedBox.shrink(),
                              ),
                              builder: (_, child) => Transform.translate(
                                offset: Offset(0, -6.h * Curves.easeInOut.transform(_float.value)),
                                child: child,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 20.h),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            widget.label ?? AppStrings.loadingAds,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.heading(fontSize: 34),
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Text(
                          AppStrings.adLoadingCuteness,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body(fontSize: 14),
                        ),
                        SizedBox(height: 26.h),
                        ExcludeSemantics(
                          child: RepaintBoundary(
                            // A ready composition paints immediately; Lottie.asset's
                            // FutureBuilder can otherwise leave its first frame empty.
                            child: composition != null
                                ? Lottie(
                                    composition: composition,
                                    controller: _loader,
                                    width: 190.w,
                                    height: 9.h,
                                    fit: BoxFit.fill,
                                  )
                                : Lottie.asset(
                                    AppIcons.splashLoaderLottie,
                                    controller: _loader,
                                    width: 190.w,
                                    height: 9.h,
                                    fit: BoxFit.fill,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void hideAdLoadingDialog() {
  final route = _loadingRoute;
  _loadingRoute = null;
  if (route?.isActive == true) route!.navigator?.removeRoute(route);
}
