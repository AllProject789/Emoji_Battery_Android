import '../../data/services/ad_service.dart';
import '../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../Widgets/custom_btn.dart';
import '../../Widgets/native_ad_card.dart';
import '../../Widgets/tap_effect.dart';
import '../../data/permission_strings.dart';
import '../../data/services/app_state_service.dart';
import '../../routes/app_pages.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Shows the "Accessibility Permission" explainer bottom sheet
/// (docs/reference/target_app/05_accessibility_sheet.png).
/// Returns true only when the user agrees to continue with the permission guide.
///
/// Opened by explicit Home Start or Apply when permission is missing.
///
/// [title] / [intro] replace the heading and the first paragraph for flows that need their own wording
/// (e.g. leaving Pet On Screen); the ad, bullets, checkbox and buttons stay the same.
Future<bool> showAccessibilityPermissionSheet({String? title, String? intro}) async {
  final result = await Get.bottomSheet<bool>(
    _AccessibilityPermissionSheet(title: title, intro: intro),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    enterBottomSheetDuration: AppMotion.medium,
    exitBottomSheetDuration: AppMotion.fast,
  );
  final agreed = result ?? false;
  // Agree closed the sheet (and maybe an interstitial): let the sheet's exit animation and the ad's return settle
  // for 1 s before the next step (the How-to-enable guide / applying) starts.
  if (agreed) await Future<void>.delayed(const Duration(seconds: 1));
  return agreed;
}

class _AccessibilityPermissionSheet extends StatefulWidget {
  const _AccessibilityPermissionSheet({this.title, this.intro});
  final String? title;
  final String? intro;

  @override
  State<_AccessibilityPermissionSheet> createState() => _AccessibilityPermissionSheetState();
}

class _AccessibilityPermissionSheetState extends State<_AccessibilityPermissionSheet> {
  bool _agreed = false;
  final _descriptionScroll = ScrollController();

  @override
  void dispose() {
    _descriptionScroll.dispose();
    super.dispose();
  }

  /// Agree → every N-th time (`int_access_count`, 2) an interstitial first, then on to the guide.
  Future<void> _onAgree() async {
    await AdService.maybe?.showCountedInterstitial(AdKey.interstitialAccess);
    if (mounted) Get.back(result: true);
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg.r)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 12.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44.w,
                    height: 5.h,
                    decoration: BoxDecoration(
                      color: AppColors.lilac,
                      borderRadius: BorderRadius.circular(AppRadii.pill.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Center(
                  child: Text(
                    widget.title ?? PermissionStrings.title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.title(fontSize: 22),
                  ),
                ),
                SizedBox(height: 14.h),
                Flexible(
                  child: Scrollbar(
                    controller: _descriptionScroll,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      key: const ValueKey('permission-description'),
                      controller: _descriptionScroll,
                      padding: EdgeInsets.only(right: 8.w),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _explanation()),
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                _AgreeCheckbox(value: _agreed, onChanged: () => setState(() => _agreed = !_agreed)),
                SizedBox(height: 16.h),
                AppGradientButton(title: PermissionStrings.agree, onPressed: _agreed ? _onAgree : null),
                SizedBox(height: 12.h),
                AppOutlinedButton(title: PermissionStrings.close, onPressed: () => Get.back(result: false)),
                NativeAdCard(
                  margin: EdgeInsets.only(top: 14.h),
                  placement: AdKey.nativePermission,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _explanation() {
    final style = AppTextStyles.body();
    return [
      Text(widget.intro ?? PermissionStrings.intro, style: style),
      SizedBox(height: 10.h),
      Text(PermissionStrings.usedFor, style: style),
      SizedBox(height: 4.h),
      for (final b in PermissionStrings.bullets)
        Padding(
          padding: EdgeInsets.only(bottom: 4.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: style),
              Expanded(child: Text(b, style: style)),
            ],
          ),
        ),
      SizedBox(height: 6.h),
      Text(PermissionStrings.privacy, style: style),
    ];
  }
}

class _AgreeCheckbox extends StatelessWidget {
  const _AgreeCheckbox({required this.value, required this.onChanged});
  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onChanged,
      scale: 0.98,
      child: Row(
        children: [
          AnimatedContainer(
            duration: AppMotion.fast,
            width: 24.r,
            height: 24.r,
            decoration: BoxDecoration(
              gradient: value ? AppGradients.brand : null,
              color: value ? null : AppColors.surface,
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(color: value ? AppColors.secondary : AppColors.primary, width: 1.8),
            ),
            child: AnimatedScale(
              scale: value ? 1 : 0,
              duration: AppMotion.fast,
              curve: Curves.easeOutBack,
              child: Icon(Icons.check_rounded, size: 18.r, color: AppColors.white),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              PermissionStrings.agreeTerms,
              style: AppTextStyles.subtitle(color: AppColors.primary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Leaving a screen whose feature needs the overlay (Pet On Screen) while Accessibility is still off: offer the same
/// permission sheet with its own wording, and on Agree open the how-to-enable guide. Close does nothing.
Future<void> offerAccessibilityOnLeave({String? title, String? intro}) async {
  final state = AppStateService.to;
  await state.refreshPermission();
  if (state.permissionGranted.value) return;
  if (!await showAccessibilityPermissionSheet(title: title, intro: intro)) return;
  await Get.toNamed(Routes.howToEnable);
  await state.refreshPermission();
}
