import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/custom_btn.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../data/gesture_strings.dart';
import '../../../data/app_strings.dart';
import '../../../data/services/app_state_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/gesture_controller.dart';
import '../../../data/services/tap_analytics.dart';

class GestureView extends GetView<GestureController> {
  const GestureView({super.key});
  @override
  Widget build(BuildContext context) => GradientScaffold(
    body: Column(
      children: [
        SimpleScreenHeader(title: GestureStrings.title),
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(16.r),
            children: [
              AppCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.touch_app_outlined, color: AppColors.primary, size: 30.r),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(GestureStrings.title, style: AppTextStyles.subtitle()),
                              Text(GestureStrings.hint, style: AppTextStyles.body(fontSize: 13)),
                            ],
                          ),
                        ),
                        Obx(
                          () => Switch(
                            value: controller.config.value.enabled,
                            onChanged: (v) => controller.save(controller.config.value.withEnabled(v)),
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 28.h, color: AppColors.lilac),
                    for (final entry in GestureStrings.gestures.entries)
                      Obx(() {
                        final config = controller.config.value;
                        final action = config.action(entry.key);
                        final label = GestureStrings.actions[action] ?? GestureStrings.actions['none']!;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          enabled: config.enabled,
                          leading: Icon(switch (entry.key) {
                            'down' => Icons.swipe_down_rounded,
                            'right' => Icons.swipe_right_rounded,
                            _ => Icons.touch_app_outlined,
                          }, color: config.enabled ? AppColors.primary : AppColors.textSecondary),
                          title: Text(entry.value, style: AppTextStyles.subtitle(fontSize: 15)),
                          subtitle: Text(
                            action == 'open_app'
                                ? '$label · ${controller.appName(entry.key) ?? GestureStrings.unavailable}'
                                : label,
                            style: AppTextStyles.body(fontSize: 13),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 22.r),
                          onTap: () => _chooseAction(context, entry.key),
                        );
                      }),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              Obx(
                () => AppStateService.to.permissionGranted.value && AppStateService.to.overlayOn.value
                    ? const SizedBox.shrink()
                    : Text(GestureStrings.permission, style: AppTextStyles.body(fontSize: 13)),
              ),
              NativeAdCard(
                margin: EdgeInsets.only(top: 18.h),
                placement: AdKey.nativeGesture,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Future<void> _chooseAction(BuildContext context, String gesture) async {
    var selected = controller.config.value.action(gesture);
    var package = controller.config.value.app(gesture);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg.r)),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 650.h),
            child: Padding(
              padding: EdgeInsets.all(16.r),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(GestureStrings.selectAction, style: AppTextStyles.title())),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const TrackTap('close', child: Icon(Icons.close_rounded, color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: RadioGroup<String>(
                        groupValue: selected,
                        onChanged: (value) async {
                          if (value == null) return;
                          var nextPackage = package;
                          if (value == 'open_app') {
                            nextPackage = await _chooseApp(context);
                            if (nextPackage == null || !context.mounted) return;
                          }
                          setState(() {
                            selected = value;
                            package = value == 'open_app' ? nextPackage : null;
                          });
                        },
                        child: Column(
                          children: [
                            for (final entry in GestureStrings.actions.entries)
                              RadioListTile<String>(
                                value: entry.key,
                                activeColor: AppColors.secondary,
                                contentPadding: EdgeInsets.zero,
                                title: Text(entry.value, style: AppTextStyles.body(color: AppColors.textPrimary)),
                                subtitle: entry.key == 'open_app' && selected == 'open_app'
                                    ? Text(
                                        controller.apps.firstWhereOrNull((a) => a['package'] == package)?['label'] ??
                                            GestureStrings.unavailable,
                                        style: AppTextStyles.caption(),
                                      )
                                    : null,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (selected == 'open_app')
                    TextButton(
                      onPressed: () async {
                        final nextPackage = await _chooseApp(context);
                        if (nextPackage == null || !context.mounted) return;
                        setState(() => package = nextPackage);
                      },
                      child: Text(
                        GestureStrings.changeApp,
                        style: AppTextStyles.subtitle(color: AppColors.primary, fontSize: 14),
                      ),
                    ),
                  AppGradientButton(title: AppStrings.apply, onPressed: () => Navigator.pop(dialogContext, true)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result == true) {
      await controller.save(controller.config.value.withAction(gesture, selected, package));
    }
  }

  Future<String?> _chooseApp(BuildContext context) async {
    await controller.loadApps();
    if (!context.mounted) return null;
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: 520.h,
          child: Column(
            children: [
              SimpleScreenHeader(title: GestureStrings.selectApp),
              Expanded(
                child: controller.apps.isEmpty
                    ? Center(child: Text(GestureStrings.noApps, style: AppTextStyles.body()))
                    : ListView.builder(
                        itemCount: controller.apps.length,
                        itemBuilder: (_, i) {
                          final app = controller.apps[i];
                          return ListTile(
                            title: Text(app['label']!, style: AppTextStyles.subtitle(fontSize: 15)),
                            onTap: () => Navigator.pop(context, app['package']),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
