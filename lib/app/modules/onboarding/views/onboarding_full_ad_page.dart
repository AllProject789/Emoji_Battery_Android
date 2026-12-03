import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/ad_keys.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/remote_config_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/onboarding_controller.dart';

/// The full-screen native ad as a real swipe page between onboarding 2 and 3. The onboarding pager owns the swipe
/// (page index [OnboardingController.adIndex]); this overlay is drawn on top of everything and follows the pager's
/// position, so the ad slides in and out like any other page while the dots stay at three.
///
/// Loads off-screen first. Entering retries a failed preload and waits for its
/// result for at most 6 seconds on this page. Failure/timeout skips; a loaded
/// ad runs the existing 3-second countdown before the user can leave.
class OnboardingFullAd extends StatefulWidget {
  const OnboardingFullAd({super.key, required this.controller});
  final OnboardingController controller;

  @override
  State<OnboardingFullAd> createState() => _OnboardingFullAdState();
}

class _OnboardingFullAdState extends State<OnboardingFullAd> with SingleTickerProviderStateMixin {
  static const _countdown = Duration(seconds: 3);
  static const _maxVisibleWait = Duration(seconds: 6);

  NativeAd? _ad;
  bool _failed = false;
  bool _timerStarted = false;
  Drag? _drag;
  Worker? _activeWorker;
  int _generation = 0;
  Timer? _visibleWait;
  bool _skipScheduled = false;

  late final AnimationController _timer;

  OnboardingController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _timer = AnimationController(vsync: this, duration: _countdown)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.controller.adCanLeave.value = true;
      });
    RemoteConfigService.revision.addListener(_configChanged);
    unawaited(_load());
    _activeWorker = ever(c.adActive, (_) => _activeChanged());
    if (c.adActive.value) _activeChanged();
  }

  Future<void> _load() async {
    final generation = _generation;
    NativeAd? ad;
    try {
      ad = await AdService.maybe?.loadNative(AdKey.nativeObFull);
    } catch (_) {
      // A bridge/request exception has the same result as no fill.
    }
    if (!mounted || generation != _generation) {
      ad?.dispose();
      return;
    }
    setState(() {
      _ad = ad;
      _failed = ad == null;
    });
    _sync();
  }

  void _activeChanged() {
    if (!c.adActive.value) {
      _visibleWait?.cancel();
      _visibleWait = null;
      _skipScheduled = false;
      return;
    }
    if (!(AdService.maybe?.willShow(AdKey.nativeObFull) ?? false)) {
      _skip();
      return;
    }
    if (_ad == null) {
      c.adCanLeave.value = false;
      // An off-screen failure must not decide the result of the visible page.
      if (_failed) {
        _generation++;
        setState(() => _failed = false);
        unawaited(_load());
      }
    }
    _sync();
  }

  void _skip() {
    _visibleWait?.cancel();
    _visibleWait = null;
    if (_skipScheduled || !c.adActive.value) return;
    _skipScheduled = true;
    final generation = _generation;
    c.adCanLeave.value = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _generation && c.adActive.value && _skipScheduled) c.next();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _configChanged() {
    if (!mounted) return;
    _generation++;
    _skipScheduled = false;
    _ad?.dispose();
    _timer.reset();
    setState(() {
      _ad = null;
      _timerStarted = false;
      _failed = !(AdService.maybe?.willShow(AdKey.nativeObFull) ?? false);
    });
    if (_failed) {
      _sync();
    } else {
      c.adCanLeave.value = false;
      _sync();
      unawaited(
        Future<void>(() {
          if (mounted) _load();
        }),
      );
    }
  }

  /// Loading has a separate visible-page deadline from the loaded-ad countdown.
  void _sync() {
    if (!c.adActive.value) return;
    if (_failed) {
      _skip();
      return;
    }
    if (_ad == null) {
      _visibleWait ??= Timer(_maxVisibleWait, () {
        if (!mounted || !c.adActive.value || _ad != null) return;
        _generation++; // Dispose a result that arrives after the page timed out.
        setState(() => _failed = true);
        _skip();
      });
      return;
    }
    _visibleWait?.cancel();
    _visibleWait = null;
    if (!_timerStarted) {
      _timerStarted = true;
      c.adCanLeave.value = false;
      _timer.forward();
    } else {
      c.adCanLeave.value = _timer.isCompleted;
    }
  }

  @override
  void dispose() {
    RemoteConfigService.revision.removeListener(_configChanged);
    _generation++;
    _visibleWait?.cancel();
    _activeWorker?.dispose();
    _timer.dispose();
    _ad?.dispose();
    super.dispose();
  }

  // The overlay covers the pager, so it forwards horizontal drags to it (only once leaving is allowed).
  void _dragStart(DragStartDetails d) {
    if (!c.adCanLeave.value || !c.pageController.hasClients) return;
    _drag = c.pageController.position.drag(d, () => _drag = null);
  }

  void _dragUpdate(DragUpdateDetails d) => _drag?.update(d);

  void _dragEnd(DragEndDetails d) {
    _drag?.end(d);
    _drag = null;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: c.pageController,
      builder: (context, child) {
        final pc = c.pageController;
        final p = (pc.hasClients ? pc.page : null) ?? c.page.value.toDouble();
        final dx = (OnboardingController.adIndex - p) * width; // 0 when the ad page is centred
        if (dx.abs() >= width) return const SizedBox.shrink(); // fully off-screen
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: GestureDetector(
        // Shimmer / empty areas: swipe works anywhere; over the ad (a native platform view that eats drags) the
        // edge strips below carry the swipe, so the ad itself stays tappable.
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: _dragStart,
        onHorizontalDragUpdate: _dragUpdate,
        onHorizontalDragEnd: _dragEnd,
        child: ColoredBox(
          color: AppColors.white,
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: _ad != null ? AdWidget(ad: _ad!) : const NativeAdShimmer(style: NativeStyle.full),
                ),
                for (final left in [true, false])
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: left ? 0 : null,
                    right: left ? null : 0,
                    width: 32.w,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragStart: _dragStart,
                      onHorizontalDragUpdate: _dragUpdate,
                      onHorizontalDragEnd: _dragEnd,
                    ),
                  ),
                // Loading (shimmer): no timer, no skip.
                if (_ad != null)
                  Positioned(
                    top: 12.h,
                    right: 12.w,
                    child: Obx(
                      () => AnimatedSwitcher(
                        duration: AppMotion.medium,
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: ScaleTransition(scale: a, child: child),
                        ),
                        child: c.adCanLeave.value
                            ? _SkipButton(key: const ValueKey('skip'), onTap: c.next)
                            : _CountdownRing(
                                key: const ValueKey('timer'),
                                timer: _timer,
                                seconds: _countdown.inSeconds,
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 3-2-1 in the middle, a grey circle with a ring that empties as the time runs out.
class _CountdownRing extends StatelessWidget {
  const _CountdownRing({super.key, required this.timer, required this.seconds});
  final AnimationController timer;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final size = 40.r;
    return AnimatedBuilder(
      animation: timer,
      builder: (_, _) {
        final left = (seconds * (1 - timer.value)).ceil().clamp(1, seconds);
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.black.withValues(alpha: 0.35)),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size - 4.r,
                height: size - 4.r,
                child: CircularProgressIndicator(
                  value: 1 - timer.value,
                  strokeWidth: 3.r,
                  color: AppColors.white,
                  backgroundColor: AppColors.white.withValues(alpha: 0.3),
                ),
              ),
              Text('$left', style: AppTextStyles.subtitle(color: AppColors.white, fontSize: 16)),
            ],
          ),
        );
      },
    );
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.black.withValues(alpha: 0.35)),
        child: Icon(Icons.keyboard_double_arrow_right_rounded, size: 24.r, color: AppColors.white),
      ),
    );
  }
}
