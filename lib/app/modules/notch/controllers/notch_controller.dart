import 'package:get/get.dart';

import '../../../Widgets/unlock_sheet.dart';
import '../../permission/apply_status_bar_config.dart';
import '../../../data/app_strings.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/services/app_state_service.dart';
import '../../../helper/app_toast.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../not_allowed/hide_apps_sheet.dart';

/// Notch screen: notch / dynamic-island style on the status bar. Draft until Apply.
class NotchController extends GetxController {
  final notches = MockCatalog.notches;

  late final Rx<StatusBarConfig> draft;

  @override
  void onInit() {
    super.onInit();
    final applied = AppStateService.to.config.value;
    final firstTime = applied.notchId == null;
    draft = applied
        .copyWith(notchEnabled: firstTime ? true : applied.notchEnabled, notchId: applied.notchId ?? notches.first.id)
        .obs;
  }

  bool get enabled => draft.value.notchEnabled;
  String? get selectedId => draft.value.notchId;
  CatalogItem get selectedItem => notches.firstWhereOrNull((e) => e.id == selectedId) ?? notches.first;

  void setEnabled(bool v) {
    draft.value = draft.value.copyWith(notchEnabled: v);
    if (!v) AppStateService.to.turnOffNow((c) => c.copyWith(notchEnabled: false));
  }

  void select(CatalogItem item) => draft.value = draft.value.copyWith(notchId: item.id, notchEnabled: true);

  Future<void> apply() async {
    if (enabled && !await ensureUnlocked(selectedItem)) return;
    if (!await applyStatusBarConfig(draft.value)) return;
    showAppToast(AppStrings.appliedSuccess);
    Get.back();
    showHideAppsSheet();
  }
}
