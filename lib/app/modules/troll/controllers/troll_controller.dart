import 'package:get/get.dart';

import '../../../Widgets/unlock_sheet.dart';
import '../../permission/apply_status_bar_config.dart';
import '../../../data/app_strings.dart';
import '../../../data/customize_strings.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/services/app_state_service.dart';
import '../../../helper/app_toast.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../not_allowed/hide_apps_sheet.dart';

/// Battery Troll: fake battery % (0–150) + troll template. Keeps a draft, writes on Apply.
class TrollController extends GetxController {
  final templates = MockCatalog.trollTemplates;

  late final Rx<StatusBarConfig> draft;

  /// Whether troll mode is currently applied (shows "Turn off troll mode").
  final isApplied = false.obs;

  @override
  void onInit() {
    super.onInit();
    final applied = AppStateService.to.config.value;
    isApplied.value = applied.trollEnabled;
    draft = applied.copyWith(trollEnabled: true, trollTemplateId: applied.trollTemplateId ?? templates.first.id).obs;
  }

  int get percent => draft.value.trollPercent;
  String? get selectedId => draft.value.trollTemplateId;

  void setPercent(double v) => draft.value = draft.value.copyWith(trollPercent: v.round().clamp(0, 150));

  void selectTemplate(CatalogItem item) => draft.value = draft.value.copyWith(trollTemplateId: item.id);

  Future<void> apply() async {
    final item = MockCatalog.byId(selectedId ?? templates.first.id) ?? templates.first;
    if (!await ensureUnlocked(item)) return;
    if (!await applyStatusBarConfig(
      draft.value.copyWith(trollEnabled: true, trollPercent: percent, trollTemplateId: item.id),
    )) {
      return;
    }
    showAppToast(AppStrings.appliedSuccess);
    Get.back();
    showHideAppsSheet();
  }

  Future<void> turnOff() async {
    await AppStateService.to.applyConfig(AppStateService.to.config.value.copyWith(trollEnabled: false));
    showAppToast(CustomizeStrings.trollOff);
    Get.back();
  }
}
