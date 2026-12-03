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

/// Animation screen: animated pet on the status bar. Keeps a draft, writes on Apply.
class AnimationFxController extends GetxController {
  static const minSize = 16.0;
  static const maxSize = 48.0;

  final animations = MockCatalog.animations;

  late final Rx<StatusBarConfig> draft;

  @override
  void onInit() {
    super.onInit();
    final applied = AppStateService.to.config.value;
    final firstTime = applied.animationId == null;
    draft = applied
        .copyWith(
          animationEnabled: firstTime ? true : applied.animationEnabled,
          animationId: applied.animationId ?? animations.first.id,
          animationSizeDp: applied.animationSizeDp.clamp(minSize, maxSize),
        )
        .obs;
  }

  bool get enabled => draft.value.animationEnabled;
  double get size => draft.value.animationSizeDp;
  String? get selectedId => draft.value.animationId;
  CatalogItem get selectedItem => animations.firstWhereOrNull((e) => e.id == selectedId) ?? animations.first;

  void setEnabled(bool v) {
    draft.value = draft.value.copyWith(animationEnabled: v);
    if (!v) AppStateService.to.turnOffNow((c) => c.copyWith(animationEnabled: false));
  }

  void setSize(double v) => draft.value = draft.value.copyWith(animationSizeDp: v.roundToDouble());

  void select(CatalogItem item) => draft.value = draft.value.copyWith(animationId: item.id, animationEnabled: true);

  Future<void> apply() async {
    if (enabled && !await ensureUnlocked(selectedItem)) return;
    if (!await applyStatusBarConfig(draft.value)) return;
    showAppToast(AppStrings.appliedSuccess);
    Get.back();
    showHideAppsSheet();
  }
}
