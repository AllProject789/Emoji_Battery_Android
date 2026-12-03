import 'package:get/get.dart';

import '../../../data/app_strings.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/overlay_service.dart';
import '../../../helper/app_toast.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../../Widgets/unlock_sheet.dart';
import '../../permission/apply_status_bar_config.dart';

/// Which art a side of the island pill shows.
enum IslandSide { none, pendant, emoji }

/// Dynamic Island (reference flow): enable switch, pendant library, Setting / Island / Position sheets.
/// Draft until Apply. While open, the native overlay hides its island and this screen draws the draft
/// at the same screen position.
class IslandController extends GetxController {
  final categories = MockCatalog.pendantCategories;
  late final RxString tab = categories.first.id.obs;
  late final Rx<StatusBarConfig> draft;

  /// Emoji choices for the pill's sides.
  late final List<CatalogItem> sideEmojis = MockCatalog.emojis('cute');

  /// Preview the charging state in the stage (Island sheet → tap the Charging pill).
  final RxBool previewCharging = false.obs;

  static const minOffsetX = -140.0;
  static const maxOffsetX = 140.0;
  static const minOffsetY = -4.0;
  static const maxOffsetY = 60.0;
  static const minScale = 0.7;
  static const maxScale = 1.5;

  List<CatalogItem> get library => MockCatalog.pendants(tab.value);
  StatusBarConfig get c => draft.value;

  @override
  void onInit() {
    super.onInit();
    final applied = AppStateService.to.config.value;
    final pendant = applied.islandPendantId ?? library.first.id;
    draft = applied
        .copyWith(
          islandEnabled: applied.islandPendantId == null || applied.islandEnabled,
          islandPendantId: pendant,
          // First visit: tiny copies of the pendant on both sides (reference default).
          islandLeftId: applied.islandPendantId == null ? pendant : null,
          islandRightId: applied.islandPendantId == null ? pendant : null,
        )
        .obs;
    // The overlay window sits above the app, so the live preview is drawn natively from the draft.
    _sendPreview();
    _workers = [
      debounce(draft, (_) => _sendPreview(), time: const Duration(milliseconds: 40)),
      ever(previewCharging, (_) => _sendPreview()),
    ];
  }

  late final List<Worker> _workers;

  void _sendPreview() => OverlayService.previewIsland(draft.value, charging: previewCharging.value);

  /// Native overlay running → it shows the draft; otherwise the screen draws it itself.
  bool get nativePreview => AppStateService.to.permissionGranted.value && AppStateService.to.overlayOn.value;

  @override
  void onClose() {
    for (final w in _workers) {
      w.dispose();
    }
    OverlayService.previewIsland(null);
    super.onClose();
  }

  void _set(StatusBarConfig next) => draft.value = next;

  void selectTab(String id) => tab.value = id;
  void setEnabled(bool v) {
    _set(c.copyWith(islandEnabled: v));
    if (!v) AppStateService.to.turnOffNow((a) => a.copyWith(islandEnabled: false));
  }

  /// Selecting is free (premium pendants show a 👑); the unlock sheet appears on Apply.
  void selectPendant(CatalogItem item) {
    final old = c.islandPendantId;
    // Sides that mirrored the old pendant follow the new one.
    _set(
      c.copyWith(
        islandPendantId: item.id,
        islandEnabled: true,
        islandShowPendant: true,
        islandLeftId: c.islandLeftId == old ? item.id : null,
        islandRightId: c.islandRightId == old ? item.id : null,
      ),
    );
  }

  // Setting sheet
  void setShowPendant(bool v) => _set(c.copyWith(islandShowPendant: v));

  IslandSide sideOf(String? id) {
    if (id == null) return IslandSide.none;
    return id == c.islandPendantId ? IslandSide.pendant : IslandSide.emoji;
  }

  void setSide({required bool left, required IslandSide side}) {
    final id = switch (side) {
      IslandSide.none => null,
      IslandSide.pendant => c.islandPendantId,
      IslandSide.emoji => sideEmojis.first.id,
    };
    _set(
      left
          ? c.copyWith(islandLeftId: id, clearIslandLeft: id == null)
          : c.copyWith(islandRightId: id, clearIslandRight: id == null),
    );
  }

  void setSideEmoji({required bool left, required CatalogItem item}) =>
      _set(left ? c.copyWith(islandLeftId: item.id) : c.copyWith(islandRightId: item.id));

  // Island sheet
  void setResident(bool v) => _set(c.copyWith(islandResident: v));
  void setCharging(bool v) => _set(c.copyWith(islandCharging: v));
  void togglePreviewCharging() => previewCharging.toggle();

  // Position sheet
  void setOffsetX(double v) => _set(c.copyWith(islandOffsetX: v));
  void setOffsetY(double v) => _set(c.copyWith(islandOffsetY: v));
  void setScale(double v) => _set(c.copyWith(islandScale: v));
  void resetPosition() => _set(c.copyWith(islandOffsetX: 0, islandOffsetY: 0, islandScale: 1));

  Future<void> apply() async {
    final pendant = c.islandPendantId == null ? null : MockCatalog.byId(c.islandPendantId!);
    if (c.islandEnabled && pendant != null && !await ensureUnlocked(pendant)) return;
    if (!await applyStatusBarConfig(c)) return;
    showAppToast(AppStrings.appliedSuccess);
    Get.back();
  }
}
