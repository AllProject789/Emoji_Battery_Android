import '../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../Widgets/app_launcher_icon.dart';
import '../../Widgets/custom_btn.dart';
import '../../Widgets/native_ad_card.dart';
import '../../data/services/app_state_service.dart';
import '../../data/services/overlay_service.dart';
import '../../data/services/storage_service.dart';
import '../../data/settings_strings.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// "Apps that hide Battery-Icon" sheet shown right after a successful Apply (reference app flow).
/// Real installed apps + switches; **Set** saves them as Not-Allowed apps (overlay hides there).
Future<void> showHideAppsSheet() => Get.bottomSheet<void>(
  const _HideAppsSheet(),
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  enterBottomSheetDuration: AppMotion.medium,
  exitBottomSheetDuration: AppMotion.fast,
);

class _HideAppsSheet extends StatefulWidget {
  const _HideAppsSheet();

  @override
  State<_HideAppsSheet> createState() => _HideAppsSheetState();
}

class _HideAppsSheetState extends State<_HideAppsSheet> {
  static const _ownPackage = 'com.emoji.battery.and.icon.changer';

  final Set<String> _selected = {...StorageService.notAllowedApps};
  List<Map<String, String>>? _apps;

  @override
  void initState() {
    super.initState();
    OverlayService.launchableApps().then((list) {
      if (!mounted) return;
      setState(
        () => _apps = [
          for (final a in list)
            if (a['package'] != _ownPackage) a,
        ],
      );
    });
  }

  Future<void> _set() async {
    await AppStateService.to.setNotAllowedApps(_selected.toSet());
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44.w,
                  height: 5.h,
                  decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(3.r)),
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                SettingsStrings.hideAppsTitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.title(fontSize: 20),
              ),
              SizedBox(height: 8.h),
              Text(
                SettingsStrings.hideAppsSubtitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.body(fontSize: 13),
              ),
              SizedBox(height: 12.h),
              SizedBox(height: 210.h, child: _list()),
              SizedBox(height: 14.h),
              AppGradientButton(title: SettingsStrings.set, onPressed: _set),
              NativeAdCard(
                margin: EdgeInsets.only(top: 12.h),
                placement: AdKey.nativeHideApps,
                height: 150,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list() {
    final apps = _apps;
    if (apps == null) return const Center(child: CircularProgressIndicator());
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: apps.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: AppColors.lilac.withValues(alpha: 0.6)),
      itemBuilder: (_, i) {
        final pkg = apps[i]['package']!;
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Row(
            children: [
              AppLauncherIcon(package: pkg),
              SizedBox(width: 14.w),
              Expanded(
                child: Text(
                  apps[i]['label'] ?? pkg,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.subtitle(fontSize: 15),
                ),
              ),
              Switch(
                value: _selected.contains(pkg),
                onChanged: (v) => setState(() => v ? _selected.add(pkg) : _selected.remove(pkg)),
              ),
            ],
          ),
        );
      },
    );
  }
}
