import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../Widgets/custom_btn.dart';
import '../../../data/ad_keys.dart';
import '../../../data/home_strings.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/remote_config_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Exit confirmation: snapshot a compatible ready native before opening; never load one here.
Future<bool> showExitSheet() async {
  final cached = AdService.maybe?.takeCachedNativeForExit();
  final ok = await Get.bottomSheet<bool>(
    _ExitSheet(cached: cached),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.black.withValues(alpha: 0.45),
  );
  return ok ?? false;
}

class _ExitSheet extends StatefulWidget {
  const _ExitSheet({this.cached});
  final ({NativeAd ad, NativeStyle style})? cached;

  @override
  State<_ExitSheet> createState() => _ExitSheetState();
}

class _ExitSheetState extends State<_ExitSheet> {
  @override
  void dispose() {
    widget.cached?.ad.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('exit_sheet'),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42.w,
                height: 4.h,
                decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(AppRadii.pill.r)),
              ),
              SizedBox(height: 14.h),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.cached case final cached?)
                        Padding(
                          padding: EdgeInsets.only(bottom: 18.h),
                          child: SizedBox(
                            key: const ValueKey('exit_cached_native'),
                            height: cached.style.height, // Actual factory dp; fixed for this sheet's lifetime.
                            width: double.infinity,
                            child: ValueListenableBuilder<int>(
                              valueListenable: RemoteConfigService.revision,
                              builder: (_, _, _) => Obx(() {
                                // Config/premium may hide the ad, but cannot resize an already-open sheet.
                                final ads = AdService.maybe;
                                final ready = ads?.ready.value ?? false;
                                if (!ready || !(ads?.willShow(AdKey.nativeExit) ?? false)) {
                                  return const SizedBox.expand();
                                }
                                final collapsible = cached.style == NativeStyle.collapsible;
                                final radius = BorderRadius.circular((collapsible ? AppRadii.sm : AppRadii.md).r);
                                return Container(
                                  decoration: BoxDecoration(color: AppColors.white, borderRadius: radius),
                                  foregroundDecoration: BoxDecoration(
                                    borderRadius: radius,
                                    border: Border.all(
                                      color: collapsible ? AppColors.adLoadingBorder : AppColors.lilac,
                                      width: collapsible ? 0.6 : 1.2,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: AdWidget(key: ObjectKey(cached.ad), ad: cached.ad),
                                );
                              }),
                            ),
                          ),
                        ),
                      Text(
                        HomeStrings.exitTitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.heading(fontSize: 24),
                      ),
                      SizedBox(height: 8.h),
                      Text(HomeStrings.exitMessage, textAlign: TextAlign.center, style: AppTextStyles.body()),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 24.h),
              Row(
                textDirection: TextDirection.ltr,
                children: [
                  Expanded(
                    child: AppOutlinedButton(
                      title: HomeStrings.exitConfirm,
                      height: 50,
                      fitLabel: true,
                      onPressed: () => Get.back(result: true),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: AppGradientButton(
                      title: HomeStrings.exitCancel,
                      height: 50,
                      fontSize: 16,
                      fitLabel: true,
                      onPressed: () => Get.back(result: false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
