import '../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../data/app_strings.dart';
import '../data/services/ad_service.dart';
import '../data/services/app_state_service.dart';
import '../data/paywall_placements.dart';
import '../helper/app_toast.dart';
import '../helper/paywall_flow.dart';
import '../model/catalog_item.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'custom_btn.dart';
import 'native_ad_card.dart';

/// Call before using any item. Returns true if the item is usable
/// (free, already unlocked, or unlocked now via "Get it Free").
///
/// ```dart
/// if (!await ensureUnlocked(item)) return;
/// ```
Future<bool> ensureUnlocked(CatalogItem item) async {
  if (!AppStateService.to.isLocked(item)) return true;
  final ok = await Get.bottomSheet<bool>(
    UnlockSheet(item: item),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
  return ok ?? false;
}

/// Shown on EVERY Apply (Editor, Troll, Notch, Animation, Stickers, Pets, Island…) before the config is
/// applied: "Get it Free" runs the (mock) rewarded ad, "Get All Styles" is the paywall (later phase).
/// Returns true when the user may continue (ad watched / premium user), false when the sheet was dismissed.
Future<bool> showApplySheet() async {
  if (AppStateService.to.isPremium.value) return true;
  final ok = await Get.bottomSheet<bool>(
    const UnlockSheet(),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
  return ok ?? false;
}

/// "Unlock Items" bottom sheet: Get it Free (rewarded ad) / Get All Styles (paywall).
/// With an [item] it unlocks that premium item; without one it just gates the Apply.
class UnlockSheet extends StatefulWidget {
  const UnlockSheet({super.key, this.item, this.title, this.requireReward = false});
  final CatalogItem? item;
  final String? title;

  /// Permanent position unlocks require an earned reward; Apply keeps its offline fallback.
  final bool requireReward;

  @override
  State<UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends State<UnlockSheet> {
  bool _loading = false;

  Future<void> _getFree() async {
    setState(() => _loading = true);
    final ads = AdService.maybe;
    if (widget.requireReward) {
      final outcome = ads != null && ads.canShow ? await ads.showRewarded() : AdOutcome.unavailable;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (outcome != AdOutcome.earned) {
        setState(() => _loading = false);
        if (outcome == AdOutcome.unavailable) showAppToast(AppStrings.rewardUnavailable, success: false);
        return;
      }
      Get.back(result: true);
      return;
    }
    var allowed = true;
    if (ads != null && ads.canShow) {
      // Real rewarded ad. Closed early → stay on the sheet; no ad available → never block the user.
      final outcome = await ads.showRewarded();
      if (outcome == AdOutcome.dismissed) {
        if (mounted) setState(() => _loading = false);
        allowed = false;
      } else if (outcome == AdOutcome.unavailable) {
        showAppToast(AppStrings.adUnavailableFree);
      }
    } else {
      // No ads here (non-Android / tests / SDK not ready): short mock loader.
      await Future.delayed(const Duration(milliseconds: 1400));
    }
    if (!allowed) return;
    final item = widget.item;
    if (item != null) AppStateService.to.unlock(item.id);
    if (!mounted) return;
    Get.back(result: true);
  }

  /// "Get All Styles" shows a spinner from the tap until the paywall is on screen (no frozen-looking button).
  bool _openingPaywall = false;

  Future<void> _getAll() async {
    if (_openingPaywall) return;
    final premium = await presentPaywall(
      source: PaywallPlacements.unlockSheet,
      onLoadingChanged: (loading) {
        if (mounted && loading != _openingPaywall) setState(() => _openingPaywall = loading);
      },
    );
    // Bought / restored premium: the sheet's job is done, let the caller continue (Apply / unlock).
    if (premium && mounted) Get.back(result: true);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 16.h + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children:
            [
                  Container(
                    width: 44.w,
                    height: 5.h,
                    decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(3.r)),
                  ),
                  SizedBox(height: 16.h),
                  Text(widget.title ?? AppStrings.unlockTitle, style: AppTextStyles.heading(fontSize: 24)),
                  SizedBox(height: 18.h),
                  AppGradientButton(
                    title: _loading ? AppStrings.loadingAd : AppStrings.getItFree,
                    onPressed: _loading ? null : _getFree,
                    leading: _loading
                        ? SizedBox(
                            width: 18.r,
                            height: 18.r,
                            child: const CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.white),
                          )
                        : Container(
                            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Text(
                              AppStrings.adBadge,
                              style: AppTextStyles.caption(color: AppColors.primary, fontSize: 11),
                            ),
                          ),
                  ),
                  SizedBox(height: 12.h),
                  AppOutlinedButton(
                    title: AppStrings.getAllStyles,
                    onPressed: _openingPaywall ? null : _getAll,
                    trailing: _openingPaywall
                        ? SizedBox(
                            width: 20.r,
                            height: 20.r,
                            child: CircularProgressIndicator(strokeWidth: 2.4.r, color: AppColors.primary),
                          )
                        : Icon(Icons.workspace_premium_rounded, color: AppColors.primary, size: 22.r),
                  ),
                  NativeAdCard(
                    margin: EdgeInsets.only(top: 14.h),
                    placement: AdKey.nativeUnlock,
                    instantSwap: true,
                    height: 190,
                  ),
                ]
                .animate(interval: AppMotion.stagger)
                .fadeIn(duration: AppMotion.medium)
                .slideY(begin: 0.15, curve: Curves.easeOutCubic),
      ),
    );
  }
}
