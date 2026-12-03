import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../main/controllers/main_controller.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/settings_strings.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/gesture_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Setting TAB body (lives inside the main shell — no scaffold here).
class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children:
                  [
                        // Hidden for premium users (card + its gap).
                        Obx(() {
                          if (AppStateService.to.isPremium.value) return const SizedBox.shrink();
                          return Padding(
                            padding: EdgeInsets.only(bottom: 14.h),
                            child: _PremiumBanner(
                              onTap: controller.openPremium,
                              loading: controller.isOpeningPaywall.value,
                            ),
                          );
                        }),
                        // Home-layout (media) native right after the Get Premium card.
                        NativeAdCard(
                          placement: AdKey.nativeSetting,
                          refreshOnTab: MainShellController.tabRefresh(2),
                          height: 190,
                          margin: EdgeInsets.only(bottom: 14.h),
                        ),
                        Obx(() {
                          final state = AppStateService.to;
                          if (!state.permissionGranted.value) return const SizedBox.shrink();
                          return _SettingRow(
                            icon: Icons.battery_charging_full_rounded,
                            title: SettingsStrings.emojiBattery,
                            showChevron: false,
                            trailing: Switch(value: state.overlayOn.value, onChanged: controller.setOverlayEnabled),
                          );
                        }),
                        _SettingRow(
                          icon: Icons.language_rounded,
                          title: SettingsStrings.languageSetting,
                          trailing: Obx(
                            () => Text(controller.languageName.value, style: AppTextStyles.body(fontSize: 14)),
                          ),
                          onTap: controller.openLanguage,
                        ),
                        _SettingRow(
                          icon: Icons.touch_app_outlined,
                          title: GestureStrings.title,
                          onTap: controller.openGesture,
                        ),
                        _SettingRow(
                          icon: Icons.block_rounded,
                          title: SettingsStrings.notAllowedApp,
                          onTap: controller.openNotAllowed,
                        ),
                        _SettingRow(
                          icon: Icons.privacy_tip_outlined,
                          title: SettingsStrings.privacyPolicy,
                          onTap: controller.openPrivacy,
                        ),
                        _SettingRow(
                          icon: Icons.description_outlined,
                          title: SettingsStrings.termsOfUse,
                          onTap: controller.openTerms,
                        ),
                        Obx(() {
                          if (!controller.showAdPrivacyRow.value || AppStateService.to.isPremium.value) {
                            return const SizedBox.shrink();
                          }
                          return _SettingRow(
                            icon: Icons.admin_panel_settings_outlined,
                            title: SettingsStrings.adPrivacyOptions,
                            onTap: controller.openAdPrivacyOptions,
                          );
                        }),
                        _SettingRow(
                          icon: Icons.share_rounded,
                          title: SettingsStrings.shareApp,
                          onTap: controller.shareApp,
                        ),
                        _SettingRow(
                          icon: Icons.star_outline_rounded,
                          title: SettingsStrings.rateUs,
                          onTap: controller.rateUs,
                        ),
                      ]
                      .animate(interval: AppMotion.stagger)
                      .fadeIn(duration: AppMotion.medium)
                      .slideY(begin: 0.12, curve: Curves.easeOutCubic),
            ),
          ),
        ),
      ],
    );
  }
}

class _PremiumBanner extends StatelessWidget {
  const _PremiumBanner({required this.onTap, required this.loading});
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: loading ? null : onTap,
      scale: 0.97,
      child: Container(
        height: 84.h,
        decoration: BoxDecoration(
          gradient: AppGradients.brand,
          borderRadius: BorderRadius.circular(AppRadii.md.r),
          boxShadow: AppShadows.glow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(start: 18.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(SettingsStrings.getPremium, style: AppTextStyles.title(color: AppColors.white, fontSize: 22)),
                    Text(
                      SettingsStrings.premiumSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body(color: AppColors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 104.w,
              height: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadiusDirectional.only(
                  topStart: Radius.circular(60.r),
                  bottomStart: Radius.circular(60.r),
                ),
              ),
              alignment: Alignment.center,
              child: loading
                  ? SizedBox(
                      width: 24.r,
                      height: 24.r,
                      child: const CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  : AppImage(
                      AppIcons.premiumCrown,
                      width: 64.r,
                      height: 64.r,
                      fallback: Icon(Icons.workspace_premium_rounded, color: AppColors.gold, size: 56.r),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.icon, required this.title, this.trailing, this.onTap, this.showChevron = true});

  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: TapEffect(
        onTap: onTap,
        scale: 0.98,
        child: Container(
          height: 56.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadii.md.r),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.textPrimary, size: 22.r),
              SizedBox(width: 14.w),
              Expanded(child: Text(title, style: AppTextStyles.subtitle(fontSize: 15))),
              if (trailing != null) ...[trailing!, SizedBox(width: 6.w)],
              if (showChevron) Icon(Icons.chevron_right_rounded, color: AppColors.textPrimary, size: 24.r),
            ],
          ),
        ),
      ),
    );
  }
}
