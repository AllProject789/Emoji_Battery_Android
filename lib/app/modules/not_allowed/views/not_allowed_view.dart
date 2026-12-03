import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_launcher_icon.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../data/settings_strings.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/not_allowed_controller.dart';

/// Not-Allowed Apps: list of apps with switches; the overlay hides in selected ones.
class NotAllowedView extends GetView<NotAllowedController> {
  const NotAllowedView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: Column(
        children: [
          SimpleScreenHeader(title: SettingsStrings.notAllowedHeader),
          Padding(
            padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 10.h),
            child: Text(
              SettingsStrings.notAllowedSubtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.body(fontSize: 13),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.loading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              final apps = controller.apps;
              return ListView.separated(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
                itemCount: apps.length,
                separatorBuilder: (_, _) => SizedBox(height: 8.h),
                itemBuilder: (_, i) => _AppRow(app: apps[i]),
              );
            }),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 12.h),
            child: AppGradientButton(title: SettingsStrings.save, onPressed: controller.save),
          ),
        ],
      ),
    );
  }
}

class _AppRow extends GetView<NotAllowedController> {
  const _AppRow({required this.app});
  final InstalledApp app;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      child: Row(
        children: [
          AppLauncherIcon(package: app.packageName),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              app.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.subtitle(fontSize: 15),
            ),
          ),
          Obx(() => Switch(value: controller.isOn(app), onChanged: (v) => controller.toggle(app, v))),
        ],
      ),
    );
  }
}
