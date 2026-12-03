import 'dart:async';

import '../data/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:shimmer/shimmer.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../data/ad_keys.dart';
import '../data/services/ad_service.dart';
import '../data/services/remote_config_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Native ad card (small template, themed pink). Real AdMob native where ads are available; the old "Native ad"
/// placeholder where they are not (non-Android, ads off, widget tests).
///
/// The ad is only requested / taken from the preload cache once the slot is actually VISIBLE on screen, shows a
/// shimmer while it loads, normally collapses on failure (onboarding can reserve blank space), and is replaced
/// when [placement] changes (language / onboarding second ad). Premium users never see it.
class NativeAdCard extends StatefulWidget {
  const NativeAdCard({
    super.key,
    required this.placement,
    this.height = 220,
    this.showPlaceholder = true,
    this.shimmerAfterInit = false,
    this.reserveSpaceOnFailure = false,
    this.suspended = false,
    this.instantSwap = false,
    this.margin = EdgeInsets.zero,
    this.refreshOnTab,
    this.cacheNextOnLeave = true,
    this.loadOnce = false,
    this.lazyTabRefresh = false,
    this.refreshOnSelection,
  });

  final AdKey placement;

  /// true → the slot is covered by something else (e.g. onboarding's full-screen native): it must not refresh on
  /// resume, or it would burn a request that can never be seen.
  final bool suspended;

  /// true → a preloaded ad is taken on first mount / placement change, without an extra shimmer frame.
  final bool instantSwap;

  /// Space around the slot that exists ONLY while an ad (or its shimmer) is shown: a failed / disabled slot leaves
  /// no gap behind.
  final EdgeInsets margin;

  /// Main-shell tabs only: (selected-tab index, this card's tab). Leaving the tab keeps the old ad untouched and
  /// requests nothing; coming back drops it, shows the shimmer and requests a new ad right after the switch (a cached
  /// ad of the same size is used if one exists). Scrolling does nothing.
  final (RxInt, int)? refreshOnTab;

  /// Optional category changes: refresh every placement `_count` changes (default 2),
  /// ignoring changes during loading and showing each loaded ad for at least three seconds.
  final RxString? refreshOnSelection;

  /// true → when the screen holding this card closes after its ad was shown, the next native of the same layout is
  /// requested into the shared cache, so the next screen with that layout shows instantly. Off for the first-run
  /// chain (splash / language / onboarding), which has its own preload plan.
  final bool cacheNextOnLeave;

  /// true → this slot asks for an ad only ONCE: becoming visible again (scrolling back) never re-requests it, even
  /// after a failure. Resume / config / tab / placement refreshes still reset it. Used by Home's repeated natives.
  final bool loadOnce;

  /// With [refreshOnTab]: on returning to the tab this slot drops its old ad but does NOT request at once — it asks
  /// for a new ad only when it is (or next becomes) visible. For slots further down a scrolling page (Home's repeated
  /// natives), where an immediate request would be wasted on a slot nobody is looking at.
  final bool lazyTabRefresh;

  /// Height of the placeholder (no real ads). A real slot takes its height from the placement's [NativeStyle].
  final double height;

  /// false → nothing at all where ads are unavailable (e.g. the splash).
  final bool showPlaceholder;

  /// true → the slot stays empty until the ad SDK has finished starting, then shimmer → ad (the splash).
  final bool shimmerAfterInit;

  /// Keep the loading slot blank on failure so onboarding controls do not jump.
  /// A placement disabled in config still collapses immediately.
  final bool reserveSpaceOnFailure;

  /// Flip to false to hide all ad placeholders (e.g. for screenshots).
  static bool showPlaceholders = true;

  @override
  State<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends State<NativeAdCard> with WidgetsBindingObserver {
  NativeAd? _ad;
  NativeAd? _collapsedAd;

  Future<void> _collapseAd() async {
    final ad = _ad;
    if (ad == null || identical(ad, _collapsedAd)) return;
    if (await AdService.maybe?.collapseNative(ad) != true) return;
    if (mounted && identical(ad, _ad)) setState(() => _collapsedAd = ad);
  }

  bool _visible = false;
  bool _loading = false;
  bool _failed = false;
  bool _attempted = false; // a request was already started for this slot (see [NativeAdCard.loadOnce])
  int _generation = 0; // bumps on placement change so a late result for the old placement is dropped
  Worker? _tabWorker;
  Worker? _selectionWorker;
  Timer? _selectionTimer;
  int _selectionChanges = 0;
  bool _selectionDue = false;
  bool _selectionReady = false;

  void _resetSelectionRefresh() {
    _selectionTimer?.cancel();
    _selectionChanges = 0;
    _selectionDue = false;
    _selectionReady = false;
  }

  void _selectionChanged() {
    final ads = AdService.maybe;
    // No-fill collapses the slot to zero height, so VisibilityDetector reports it as hidden.
    // Category changes must still be able to retry that failed slot on the next configured count.
    if ((!_visible && !_failed) || _loading || ads == null || !ads.willShow(widget.placement) || _selectionDue) return;
    final configured = RemoteConfigService.getAdsFlowInt('${widget.placement.key}_count') ?? 2;
    if (++_selectionChanges < (configured > 0 ? configured : 2)) return;
    _selectionDue = true;
    _refreshSelectionIfDue();
  }

  void _startSelectionDisplayTime() {
    if (widget.refreshOnSelection == null || _ad == null || !_visible) return;
    _selectionTimer?.cancel();
    _selectionReady = false;
    _selectionTimer = Timer(const Duration(seconds: 3), () {
      _selectionReady = true;
      _refreshSelectionIfDue();
    });
  }

  void _refreshSelectionIfDue() {
    if (!mounted || (!_visible && !_failed) || _loading || !_selectionDue || (_ad != null && !_selectionReady)) return;
    if (_failed) _visible = true; // Wake the collapsed slot; loading restores its normal visible bounds.
    _resetSelectionRefresh();
    _generation++;
    _attempted = false;
    _ad?.dispose();
    setState(() {
      _ad = null;
      _failed = false;
    });
    _requestIfVisible();
  }

  static void _log(String message) => debugPrint('[Ads] $message');

  bool _seenOnTab = false; // an ad was on screen during the current tab visit → replace it on the next visit

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    RemoteConfigService.revision.addListener(_configChanged);
    final ads = AdService.maybe;
    if (widget.instantSwap && ads != null && ads.isSupported && ads.willShow(widget.placement)) {
      _ad = ads.takeNative(widget.placement);
      _attempted = _ad != null;
    }
    final tab = widget.refreshOnTab;
    if (tab != null) _tabWorker = ever<int>(tab.$1, (i) => _tabChanged(i == tab.$2));
    final selection = widget.refreshOnSelection;
    if (selection != null) _selectionWorker = ever<String>(selection, (_) => _selectionChanged());
  }

  void _tabChanged(bool active) {
    final ads = AdService.maybe;
    if (!mounted || ads == null || !ads.isSupported) return;
    if (!active) {
      // Leaving the tab: the old ad stays exactly as it is (no shimmer while the tab fades out) and nothing is
      // requested. Only remember that an ad was seen, so the next visit replaces it.
      if (_ad != null) _seenOnTab = true;
      return;
    }
    if (widget.lazyTabRefresh) {
      // Back on the tab: drop the old ad (the slot keeps its height as a shimmer) and request a new one only when this
      // slot is on screen — right now if it is, otherwise when it is scrolled into view.
      // Failed slots have never shown an ad, but must also reset for the new tab visit.
      // Restoring their shimmer gives VisibilityDetector bounds again; off-screen slots still wait.
      if (_loading || (!_seenOnTab && !_failed)) return;
      _seenOnTab = false;
      _log('slot ${widget.placement.key}: tab return, old ad dropped (loads when visible)');
      _generation++;
      _attempted = false;
      _ad?.dispose();
      setState(() {
        _ad = null;
        _loading = false;
        _failed = false;
      });
      _requestIfVisible();
      return;
    }
    // A failed slot has zero height, so visibility alone cannot wake it on return.
    // Retry it explicitly, but let an existing request finish instead of starting another.
    if (_loading || (!_seenOnTab && !_failed)) return;
    _seenOnTab = false;
    // Back on the tab: drop the old ad, shimmer, and request the new one now (after the switch).
    _generation++;
    _attempted = false;
    _ad?.dispose();
    _visible = true;
    setState(() {
      _ad = null;
      _loading = false;
      _failed = false;
    });
    _requestIfVisible();
  }

  void _configChanged() {
    if (!mounted) return;
    _resetSelectionRefresh();
    _generation++;
    _attempted = false;
    _ad?.dispose();
    setState(() {
      _ad = null;
      _loading = false;
      _failed = false;
    });
    // Config invalidation cancels old preloads first; consume the new generation.
    unawaited(
      Future<void>(() {
        if (mounted) _requestIfVisible();
      }),
    );
  }

  /// Coming back from the background: drop the old ad and request a fresh one (shimmer meanwhile).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && widget.refreshOnSelection != null) {
      _selectionTimer?.cancel();
      _selectionReady = false;
    }
    if (state != AppLifecycleState.resumed || !mounted) return;
    final ads = AdService.maybe;
    if (widget.suspended || ads == null || !ads.isSupported || !ads.canRefreshInlineAdsOnResume || !_visible) return;
    _resetSelectionRefresh();
    _generation++;
    _attempted = false;
    _ad?.dispose();
    setState(() {
      _ad = null;
      _loading = false;
      _failed = false;
    });
    _requestIfVisible();
  }

  @override
  void didUpdateWidget(NativeAdCard old) {
    super.didUpdateWidget(old);
    if (old.placement != widget.placement) {
      _resetSelectionRefresh();
      _generation++;
      _attempted = false;
      _ad?.dispose();
      // A preloaded ad for the new placement goes in during this very build: no shimmer frame in between.
      final ads = AdService.maybe;
      _ad = (widget.instantSwap && ads != null && ads.willShow(widget.placement))
          ? ads.takeNative(widget.placement)
          : null;
      _loading = false;
      _failed = false;
      if (_ad == null) _requestIfVisible();
    }
  }

  void _onVisibility(VisibilityInfo info) {
    final visible = info.visibleFraction > 0.2;
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      _startSelectionDisplayTime();
    } else {
      _selectionTimer?.cancel();
      _selectionReady = false;
    }
    _requestIfVisible();
  }

  Future<void> _requestIfVisible() async {
    final ads = AdService.maybe;
    if (!_visible || _ad != null || _loading || ads == null || !ads.isSupported) return;
    if (widget.loadOnce && _attempted) return; // scrolled back into view: never request this slot again
    _attempted = true;
    _log('slot ${widget.placement.key}: visible, requesting');
    _loading = true;
    final generation = _generation;
    final ad = await ads.loadNative(widget.placement);
    if (!mounted || generation != _generation) {
      ad?.dispose();
      return;
    }
    setState(() {
      _loading = false;
      _ad = ad;
      _failed = ad == null;
    });
    // Start after AdWidget mounts, not while the network request is still finishing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(ad, _ad)) _startSelectionDisplayTime();
    });
  }

  @override
  void dispose() {
    _tabWorker?.dispose();
    _selectionWorker?.dispose();
    _selectionTimer?.cancel();
    if (_ad != null && widget.refreshOnTab == null && widget.cacheNextOnLeave) {
      final ads = AdService.maybe;
      if (ads != null && ads.isSupported) unawaited(ads.refillNative(widget.placement));
    }
    RemoteConfigService.revision.removeListener(_configChanged);
    WidgetsBinding.instance.removeObserver(this);
    _generation++;
    _attempted = false;
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ads = AdService.maybe;
    final realAds = ads != null && ads.isSupported;

    if (!realAds) {
      return widget.showPlaceholder && NativeAdCard.showPlaceholders
          ? Padding(
              padding: widget.margin,
              child: _placeholder(widget.height.h, label: AppStrings.nativeAd),
            )
          : const SizedBox.shrink();
    }
    return VisibilityDetector(
      key: ObjectKey(this),
      onVisibilityChanged: _onVisibility,
      child: Obx(() {
        final ready = ads.ready.value;
        if (!ads.willShow(widget.placement)) return const SizedBox.shrink();
        if (_failed) {
          // Reserved slot keeps the ad's margins too, so the content above stays exactly where it was.
          return widget.reserveSpaceOnFailure
              ? Padding(
                  padding: widget.margin,
                  child: SizedBox(height: widget.placement.nativeStyle.height, width: double.infinity),
                )
              : const SizedBox.shrink();
        }
        // Splash: nothing until init is done (keeps a 1-px box so visibility is still tracked).
        if (widget.shimmerAfterInit && !ready) return const SizedBox(height: 1, width: double.infinity);
        final ad = _ad;
        final style = widget.placement.nativeStyle;
        final collapsible = style == NativeStyle.collapsible;
        final collapsed = ad != null && identical(ad, _collapsedAd);
        final radius = BorderRadius.circular((collapsible ? AppRadii.sm : AppRadii.md).r);
        return Padding(
          padding: widget.margin,
          child: Container(
            // Plain dp, NOT `.h`: the Android layouts are fixed dp. Scaling the slot by screen height (shorter app area on
            // phones with a 3-button nav bar) cut the CTA off → AdMob "assets outside native ad view".
            height: ad == null ? style.loadingHeight : (collapsed ? NativeStyle.small.height : style.height),
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.white, borderRadius: radius),
            foregroundDecoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: collapsible ? AppColors.adLoadingBorder : AppColors.lilac,
                width: collapsible ? 0.6 : 1.2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            // AdWidget binds its Android view only on mount. A ready-to-ready placement swap must
            // remount it; otherwise pages 2/3 keep the previous ad's disposed view and paint blank.
            child: ad == null
                ? NativeAdShimmer(style: style)
                : !collapsible
                ? AdWidget(key: ObjectKey(ad), ad: ad)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      AdWidget(key: ObjectKey(ad), ad: ad),
                      if (collapsible && !collapsed)
                        Positioned(
                          top: 30,
                          right: 8,
                          child: Semantics(
                            button: true,
                            label: MaterialLocalizations.of(context).expandedIconTapHint,
                            child: GestureDetector(
                              key: const ValueKey('collapse_native_ad'),
                              onTap: _collapseAd,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: const BoxDecoration(
                                  color: AppColors.adLoadingBorder,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 24,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        );
      }),
    );
  }

  Widget _placeholder(double height, {required String label}) {
    if (!NativeAdCard.showPlaceholders) return const SizedBox.shrink();
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadii.md.r),
      ),
      // Border above the content so the "Ad" badge can't overpaint the rounded corner.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md.r),
        border: Border.all(color: AppColors.lilac, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: _AdBadge(radius: AppRadii.md.r)),
          Center(child: Text(label, style: AppTextStyles.body())),
        ],
      ),
    );
  }
}

/// Skeleton shown while a native ad loads (ported from nutrition_tracker's `NativeAdShimmer` + bones): one per layout,
/// mirroring its `res/layout/native_ad_*.xml` block for block — the media area included — so the real ad drops
/// in without a jump.
class NativeAdShimmer extends StatelessWidget {
  const NativeAdShimmer({super.key, required this.style});
  final NativeStyle style;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: style == NativeStyle.collapsible ? AppColors.adLoadingBase : AppColors.lilac,
      highlightColor: style == NativeStyle.collapsible ? AppColors.adLoadingHighlight : AppColors.white,
      child: switch (style) {
        NativeStyle.media => const _MediaBones(),
        NativeStyle.large => const _LargeBones(),
        NativeStyle.bottom => const _BottomBones(),
        NativeStyle.full => const _FullBones(),
        NativeStyle.small => const _SmallBones(),
        NativeStyle.collapsible => const _CollapsibleBones(),
        NativeStyle.compact => const _CompactBones(),
      },
    );
  }
}

/// Existing small native layout, kept separate from the Sticker collapsible variant.
class _SmallBones extends StatelessWidget {
  const _SmallBones();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(10),
      child: Row(
        children: [
          _Bone(width: 52, height: 52, radius: 10),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeadlineBones(),
                SizedBox(height: 6),
                _Bone(height: 9),
                SizedBox(height: 4),
                _Bone(height: 9),
              ],
            ),
          ),
          SizedBox(width: 8),
          _Bone(width: 88, height: 40, radius: 20),
        ],
      ),
    );
  }
}

/// Sticker-only loading strip observed on the reference: square icon, two text bars and a right-hand pill.
class _CollapsibleBones extends StatelessWidget {
  const _CollapsibleBones();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, bounds) {
        final height = bounds.hasBoundedHeight ? bounds.maxHeight : NativeStyle.small.height;
        final scale = (height / NativeStyle.small.height).clamp(0.0, 1.0);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14 * scale),
          child: Row(
            children: [
              _Bone(width: 60 * scale, height: 60 * scale, radius: 0),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: 86 / 150,
                        child: _Bone(height: 10 * scale),
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    _Bone(height: 10 * scale),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _Bone(width: 98, height: 48 * scale, radius: 24 * scale),
            ],
          ),
        );
      },
    );
  }
}

/// `native_ad_compact.xml` (splash, Meowdoku's small): icon · (headline / "Ad" + body) · CTA.
class _CompactBones extends StatelessWidget {
  const _CompactBones();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _Bone(width: 48, height: 48, radius: 10),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Bone(height: 14),
                SizedBox(height: 4),
                Row(
                  children: [
                    _Bone(width: 18, height: 12),
                    SizedBox(width: 6),
                    Expanded(child: _Bone(height: 10)),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          _Bone(width: 72, height: 46, radius: 23),
        ],
      ),
    );
  }
}

/// `native_ad_media.xml` (Home / Customize / Setting): media on the left, text + big CTA on the right.
class _MediaBones extends StatelessWidget {
  const _MediaBones();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 11, child: _Bone(radius: 0)),
        Expanded(
          flex: 10,
          child: Padding(
            padding: EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeadlineBones(),
                SizedBox(height: 8),
                _Bone(height: 9),
                SizedBox(height: 4),
                _Bone(height: 9),
                SizedBox(height: 4),
                FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: 0.6, child: _Bone(height: 9)),
                Spacer(),
                _Bone(height: 52, radius: 26),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// `native_ad_large.xml` (Language, Meowdoku's medium): icon + headline/body header, full-width media, full CTA.
class _LargeBones extends StatelessWidget {
  const _LargeBones();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Bone(width: 48, height: 48, radius: 10),
              SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeadlineBones(),
                    SizedBox(height: 6),
                    _Bone(height: 9),
                    SizedBox(height: 4),
                    _Bone(height: 9),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Expanded(child: _Bone(radius: 10)),
          SizedBox(height: 8),
          _Bone(height: 52, radius: 26),
        ],
      ),
    );
  }
}

/// `native_ad_bottom.xml` (Onboarding, nutrition_tracker's medium): text column + 130 square media, full CTA.
class _BottomBones extends StatelessWidget {
  const _BottomBones();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          _Bone(width: 36, height: 36, radius: 8),
                          SizedBox(width: 8),
                          Expanded(child: _HeadlineBones()),
                        ],
                      ),
                      SizedBox(height: 8),
                      _Bone(height: 9),
                      SizedBox(height: 4),
                      _Bone(height: 9),
                      SizedBox(height: 4),
                      FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: 0.6, child: _Bone(height: 9)),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                AspectRatio(aspectRatio: 1, child: _Bone(radius: 12)),
              ],
            ),
          ),
          SizedBox(height: 12),
          _Bone(height: 52, radius: 26),
        ],
      ),
    );
  }
}

/// `native_ad_full.xml` (full-screen onboarding page): media fills the top, then icon/headline, body, CTA.
class _FullBones extends StatelessWidget {
  const _FullBones();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _Bone(radius: 0)),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Bone(width: 44, height: 44, radius: 10),
                  SizedBox(width: 10),
                  Expanded(child: _HeadlineBones()),
                ],
              ),
              SizedBox(height: 10),
              _Bone(height: 11),
              SizedBox(height: 6),
              _Bone(height: 11),
              SizedBox(height: 6),
              FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: 0.55, child: _Bone(height: 11)),
              SizedBox(height: 14),
              _Bone(height: 56, radius: 28),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Ad" badge + headline line.
class _HeadlineBones extends StatelessWidget {
  const _HeadlineBones();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        _Bone(width: 22, height: 14, radius: 4),
        SizedBox(width: 6),
        Expanded(child: _Bone(height: 13)),
      ],
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({this.width, this.height, this.radius = 4});
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(radius)),
  );
}

class _AdBadge extends StatelessWidget {
  const _AdBadge({required this.radius});
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
      decoration: BoxDecoration(
        gradient: AppGradients.brand,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(radius), bottomRight: Radius.circular(8.r)),
      ),
      child: Text(AppStrings.adLabel, style: AppTextStyles.caption(color: AppColors.white, fontSize: 11)),
    );
  }
}

/// Expanded (collapsible) banner: a 320×50 banner that opens bottom-anchored and can be collapsed by the user.
/// Requests only while visible, gated by [placement] in the remote config, refreshed on every return from the
/// background, and gone (no gap) when it fails, the placement is off or the user is premium. Where ads are
/// unavailable it keeps the old "Banner ad" placeholder.
class BannerAdCard extends StatefulWidget {
  const BannerAdCard({super.key, required this.placement});

  final AdKey placement;

  @override
  State<BannerAdCard> createState() => _BannerAdCardState();
}

class _BannerAdCardState extends State<BannerAdCard> with WidgetsBindingObserver {
  BannerAd? _ad;
  bool _loading = false;
  int _generation = 0;
  bool _loaded = false;
  bool _failed = false;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    RemoteConfigService.revision.addListener(_configChanged);
  }

  void _configChanged() {
    if (!mounted) return;
    _generation++;
    _ad?.dispose();
    setState(() {
      _ad = null;
      _loaded = false;
      _loading = false;
      _failed = false;
    });
    unawaited(
      Future<void>(() {
        if (mounted) _load();
      }),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted || !_visible) return;
    final ads = AdService.maybe;
    if (ads == null || !ads.isSupported || !ads.canRefreshInlineAdsOnResume) return;
    _generation++;
    _loading = false;
    _ad?.dispose();
    setState(() {
      _ad = null;
      _loaded = false;
      _failed = false;
    });
    _load();
  }

  void _onVisibility(VisibilityInfo info) {
    final visible = info.visibleFraction > 0.2;
    if (visible == _visible) return;
    _visible = visible;
    _load();
  }

  Future<void> _load() async {
    final ads = AdService.maybe;
    if (!_visible || _ad != null || _loading || ads == null || !ads.isSupported || !ads.willShow(widget.placement)) {
      return;
    }
    _loading = true;
    final generation = _generation;
    while (!ads.ready.value) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!mounted || generation != _generation) return;
    }
    if (!mounted || generation != _generation) return;
    final ad = await ads.loadBanner(widget.placement);
    if (!mounted || generation != _generation) {
      ad?.dispose();
      return;
    }
    setState(() {
      _loading = false;
      _ad = ad;
      _loaded = ad != null;
      _failed = ad == null;
    });
  }

  @override
  void dispose() {
    RemoteConfigService.revision.removeListener(_configChanged);
    WidgetsBinding.instance.removeObserver(this);
    _generation++;
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ads = AdService.maybe;
    if (ads == null || !ads.isSupported) {
      if (!NativeAdCard.showPlaceholders) return const SizedBox.shrink();
      return Container(
        height: 52.h,
        width: double.infinity,
        color: AppColors.white,
        child: Stack(
          children: [
            const Positioned(left: 0, top: 0, child: _AdBadge(radius: 0)),
            Center(child: Text(AppStrings.bannerAd, style: AppTextStyles.body())),
          ],
        ),
      );
    }
    return VisibilityDetector(
      key: ObjectKey(this),
      onVisibilityChanged: _onVisibility,
      child: Obx(() {
        ads.ready.value; // Rebuild when SDK startup completes.
        final off = !ads.willShow(widget.placement);
        final ad = _ad;
        if (_failed || off) return const SizedBox.shrink();
        return Container(
          height: _loaded && ad != null ? ad.size.height.toDouble() : 52.h,
          width: double.infinity,
          color: AppColors.white,
          alignment: Alignment.center,
          child: _loaded && ad != null ? AdWidget(ad: ad) : const _BannerAdShimmer(),
        );
      }),
    );
  }
}

/// The Notch footer is a banner, so its loading skeleton fits the existing short strip.
class _BannerAdShimmer extends StatelessWidget {
  const _BannerAdShimmer();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.lilac,
      highlightColor: AppColors.white,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            _Bone(width: 32, height: 32, radius: 6),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [_Bone(height: 9), SizedBox(height: 6), _Bone(height: 7)],
              ),
            ),
            SizedBox(width: 12),
            _Bone(width: 64, height: 28, radius: 14),
          ],
        ),
      ),
    );
  }
}
