import '../../../Widgets/native_ad_card.dart';
import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../data/how_to_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/how_to_enable_controller.dart';

/// How to enable (/how-to-enable): three reference-matched steps with drawn phone mock-ups
/// (text stays crisp) and the ChatGPT tapping hand, sticky "Go to Setting".
/// Like docs/reference/15_accessibility_system_page.png, in the target app's pink style.
class HowToEnableView extends GetView<HowToEnableController> {
  const HowToEnableView({super.key});

  Widget _instruction(String template, String highlight) {
    final parts = template.split('@section');
    return Text.rich(
      TextSpan(
        text: parts.first,
        children: [
          TextSpan(
            text: '"$highlight"',
            style: AppTextStyles.subtitle(fontSize: 15, color: AppColors.primary),
          ),
          TextSpan(text: parts.length > 1 ? parts.last : ''),
        ],
      ),
      style: AppTextStyles.subtitle(fontSize: 15),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          SimpleScreenHeader(title: HowToStrings.title),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
              children: [
                SizedBox(height: 14.h),
                _Step(
                  number: 1,
                  title: _instruction(HowToStrings.step1, HowToStrings.downloadedApps),
                  phone: _PhoneMock(
                    topBar: HowToStrings.accessibility,
                    rows: [
                      _MockRow(title: HowToStrings.advanced, dim: true),
                      _MockRow(
                        title: HowToStrings.downloadedAppsRow,
                        subtitle: HowToStrings.oneService,
                        focus: true,
                        step: 1,
                      ),
                    ],
                  ),
                ),
                _Step(
                  number: 2,
                  title: _instruction(HowToStrings.step2, HowToStrings.serviceName),
                  phone: _PhoneMock(
                    topBar: HowToStrings.downloadedAppsRow,
                    rows: [
                      _MockRow(
                        title: HowToStrings.serviceName,
                        subtitle: HowToStrings.off,
                        focus: true,
                        showAppIcon: true,
                        step: 2,
                      ),
                    ],
                  ),
                ),
                _Step(
                  number: 3,
                  title: Text(HowToStrings.step3, style: AppTextStyles.subtitle(fontSize: 15)),
                  phone: _PhoneMock(
                    topBar: HowToStrings.serviceName,
                    rows: [_MockRow(title: HowToStrings.off, toggle: true, focus: true, step: 3)],
                  ),
                ),
              ],
            ),
          ),
          NativeAdCard(margin: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 0), placement: AdKey.nativeHowTo, height: 96),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
            child: AppGradientButton(title: HowToStrings.goToSetting, onPressed: controller.openSettings),
          ).animate().fadeIn(duration: AppMotion.medium).slideY(begin: 0.4, curve: Curves.easeOutCubic),
        ],
      ),
    );
  }
}

/// Numbered instruction and illustrated Android screen.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.phone});
  final int number;
  final Widget title;
  final Widget phone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: AppCard(
        padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title,
            SizedBox(height: 26.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(8.w, 16.h, 8.w, 12.h),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.md.r),
                boxShadow: AppShadows.soft,
              ),
              // The drawn phone looks real (hand taps the switch), so users tap it. Make that tap do what they meant:
              // open the Accessibility settings, same as the "Go to settings" button.
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: Get.find<HowToEnableController>().openSettings,
                child: phone,
              ),
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    ).animate(delay: AppMotion.stagger * (number + 1)).fadeIn(duration: AppMotion.medium).slideY(begin: 0.08);
  }
}

class _MockRow {
  const _MockRow({
    required this.title,
    this.subtitle,
    this.focus = false,
    this.dim = false,
    this.toggle = false,
    this.showAppIcon = false,
    this.step = 1,
  });
  final String title;
  final String? subtitle;

  /// The row to tap: lifted out of the screen like the reference, with the hand on it.
  final bool focus;
  final bool dim;

  /// Shows an Off→On switch that keeps flipping.
  final bool toggle;
  final bool showAppIcon;

  /// Which guide step this row belongs to (the hand only shows while that step is active).
  final int step;
}

/// Top of a phone (bezel + notch) showing a settings screen; the focused row floats over it.
class _PhoneMock extends StatelessWidget {
  const _PhoneMock({required this.topBar, required this.rows});
  final String topBar;
  final List<_MockRow> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: Container(
        padding: EdgeInsets.fromLTRB(6.r, 6.r, 6.r, 0),
        decoration: BoxDecoration(
          color: AppColors.textPrimary,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(10.w, 6.h, 10.w, 12.h),
          decoration: BoxDecoration(
            color: AppColors.surfaceTint,
            borderRadius: BorderRadius.vertical(top: Radius.circular(21.r)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 10.r,
                  height: 10.r,
                  decoration: const BoxDecoration(color: AppColors.textPrimary, shape: BoxShape.circle),
                ),
              ),
              SizedBox(height: 4.h),
              Row(
                children: [
                  Icon(Icons.arrow_back_ios_new_rounded, size: 13.r, color: AppColors.textPrimary),
                  SizedBox(width: 6.w),
                  Expanded(child: Text(topBar, maxLines: 2, style: AppTextStyles.subtitle(fontSize: 13))),
                ],
              ),
              SizedBox(height: 8.h),
              for (final r in rows) ...[r.focus ? _FocusRow(row: r) : _PlainRow(row: r), SizedBox(height: 6.h)],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlainRow extends StatelessWidget {
  const _PlainRow({required this.row});
  final _MockRow row;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadii.sm.r)),
      child: Text(
        row.title,
        style: AppTextStyles.body(fontSize: 12, color: AppColors.textSecondary.withValues(alpha: row.dim ? 0.7 : 1)),
      ),
    );
  }
}

/// The row to tap: bigger, white, shadowed, sticking out of the screen; a still hand pressing it on the right.
/// Nothing animates: a moving tap made users tap the drawing itself.
class _FocusRow extends StatelessWidget {
  const _FocusRow({required this.row});
  final _MockRow row;

  @override
  Widget build(BuildContext context) {
    // Step 3 shows the switch already turned on, with the hand pressing it.
    const on = true;
    final title = row.toggle ? HowToStrings.on : row.title;
    return SizedBox(
      height: row.showAppIcon ? 96.h : 64.h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -22.w,
            right: -22.w,
            top: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadii.md.r),
                border: Border.all(color: AppColors.lilac, width: 1.5),
                boxShadow: AppShadows.soft,
              ),
              child: Row(
                children: [
                  if (row.showAppIcon) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.sm.r),
                      child: AppImage(
                        AppIcons.appIcon,
                        key: const ValueKey('how-to-service-icon'),
                        width: 38.r,
                        height: 38.r,
                        fit: BoxFit.cover,
                        fallback: Icon(Icons.battery_charging_full_rounded, color: AppColors.primary, size: 38.r),
                      ),
                    ),
                    SizedBox(width: 10.w),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.subtitle(
                            fontSize: 15,
                            color: row.toggle && on ? AppColors.primary : null,
                          ),
                        ),
                        if (row.subtitle != null)
                          Text(row.subtitle!, style: AppTextStyles.caption(fontSize: 12, color: AppColors.primary)),
                      ],
                    ),
                  ),
                  if (row.toggle)
                    IgnorePointer(
                      child: Switch(value: on, onChanged: (_) {}),
                    ),
                  SizedBox(width: row.toggle ? 2.w : 56.w),
                ],
              ),
            ),
          ),
          Positioned(
            // Step 3: the switch sits at the far right, so the hand follows it (it may stick out of the card).
            right: row.toggle ? -34.w : -8.w,
            top: 14.h,
            child: _TapHand(key: row.showAppIcon ? const ValueKey('how-to-service-hand') : null),
          ),
        ],
      ),
    );
  }
}

/// Still hand (ChatGPT PNG with its own tap lines; 👆 until it exists), drawn slightly pressed toward the row.
class _TapHand extends StatelessWidget {
  const _TapHand({super.key});

  @override
  Widget build(BuildContext context) {
    const press = 3.5; // dp the hand sits toward the row, as if pressing it
    return SizedBox(
      width: 66.r,
      height: 66.r,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 6.r - press.r,
            top: 6.r - press.r,
            child: Transform.scale(
              scale: 0.96,
              child: SizedBox(
                width: 56.r,
                height: 56.r,
                child: AppImage(
                  AppIcons.howToHand,
                  fallback: Align(
                    alignment: Alignment.topLeft,
                    child: Transform.rotate(
                      angle: -0.5,
                      child: Text('👆', style: TextStyle(fontSize: 34.sp)),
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
