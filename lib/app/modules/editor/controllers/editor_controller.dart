import '../../../data/ad_keys.dart';
import '../../../data/services/ad_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../Widgets/unlock_sheet.dart';
import '../../permission/apply_status_bar_config.dart';
import '../../../data/app_strings.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/app_review_service.dart';
import '../../../helper/app_toast.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../../routes/app_pages.dart';
import '../views/widgets/discard_dialog.dart';
import '../../not_allowed/hide_apps_sheet.dart';

/// Collapsible sections of the editor card (in display order).
enum EditorSection { size, battery, emoji, theme, icons }

/// Status Bar Custom editor. Keeps a [draft] of the config; nothing is applied
/// until the user taps Apply (unlock check → AppStateService.applyConfig).
class EditorController extends GetxController {
  /// Number of grid tiles shown before "See more".
  static const collapsedCount = 8;

  late final Rx<StatusBarConfig> draft;

  /// Open sections (several may be open at once).
  final RxSet<EditorSection> expanded = <EditorSection>{EditorSection.battery}.obs;

  final RxString batteryTab = MockCatalog.categories.first.id.obs;
  final RxString emojiTab = MockCatalog.categories.first.id.obs;
  final RxBool batteryShowAll = false.obs;
  final RxBool emojiShowAll = false.obs;
  final RxBool applying = false.obs;
  final RxInt nativeAdRevision = 0.obs;
  final RxString nativeAdSelection = ''.obs;

  StatusBarConfig get _applied => AppStateService.to.config.value;

  @override
  void onInit() {
    super.onInit();
    draft = _applied.obs;
    _selectBatteryTabFor(draft.value.batteryId);
    final emojiId = draft.value.emojiId;
    if (emojiId != null) _selectEmojiTabFor(emojiId);
    _readArguments();
  }

  void _readArguments() {
    final args = Get.arguments;
    if (args is! Map) return;
    final id = args['itemId'];
    if (id is! String) return;
    final item = MockCatalog.byId(id);
    if (item == null) return;
    switch (item.kind) {
      case ItemKind.battery:
        draft.value = draft.value.copyWith(batteryId: item.id);
        _selectBatteryTabFor(item.id);
        expanded.add(EditorSection.battery);
      case ItemKind.emoji:
        draft.value = draft.value.copyWith(emojiId: item.id);
        _selectEmojiTabFor(item.id);
        expanded.add(EditorSection.emoji);
      case ItemKind.background:
        draft.value = draft.value.copyWith(backgroundId: item.id, clearBackgroundColor: true);
        expanded.add(EditorSection.theme);
      default:
        break;
    }
  }

  void _selectBatteryTabFor(String id) {
    final item = MockCatalog.byId(id);
    if (item == null || item.kind != ItemKind.battery) return;
    batteryTab.value = item.categoryId;
    final idx = MockCatalog.batteries(item.categoryId).indexWhere((e) => e.id == id);
    batteryShowAll.value = idx >= collapsedCount;
  }

  void _selectEmojiTabFor(String id) {
    final item = MockCatalog.byId(id);
    if (item == null || item.kind != ItemKind.emoji) return;
    emojiTab.value = item.categoryId;
    // One slot is taken by the "None" tile.
    final idx = MockCatalog.emojis(item.categoryId).indexWhere((e) => e.id == id);
    emojiShowAll.value = idx >= collapsedCount - 1;
  }

  // ── Sections ────────────────────────────────────────────────────────────
  bool isExpanded(EditorSection s) => expanded.contains(s);

  void toggleSection(EditorSection s) => expanded.contains(s) ? expanded.remove(s) : expanded.add(s);

  void selectBatteryTab(String id) {
    if (batteryTab.value == id) return;
    batteryTab.value = id;
    nativeAdSelection.value = 'battery:$id';
    batteryShowAll.value = false;
  }

  void selectEmojiTab(String id) {
    if (emojiTab.value == id) return;
    emojiTab.value = id;
    nativeAdSelection.value = 'emoji:$id';
    emojiShowAll.value = false;
  }

  // ── Draft edits ─────────────────────────────────────────────────────────
  void _edit(StatusBarConfig Function(StatusBarConfig c) f) => draft.value = f(draft.value);

  void setHeight(double v) => _edit((c) => c.copyWith(heightDp: v.roundToDouble()));
  void setLeftMargin(double v) => _edit((c) => c.copyWith(leftMarginDp: v.roundToDouble()));
  void setRightMargin(double v) => _edit((c) => c.copyWith(rightMarginDp: v.roundToDouble()));
  void setBatterySize(double v) => _edit((c) => c.copyWith(batterySizeDp: v.roundToDouble()));
  void setEmojiSize(double v) => _edit((c) => c.copyWith(emojiSizeDp: v.roundToDouble()));

  void selectBattery(CatalogItem item) => _edit((c) => c.copyWith(batteryId: item.id));
  void selectEmoji(CatalogItem item) => _edit((c) => c.copyWith(emojiId: item.id));
  void clearEmoji() => _edit((c) => c.copyWith(clearEmoji: true));

  void setShowPercent(bool v) => _edit((c) => c.copyWith(showPercent: v));
  void setPercentColor(Color v) => _edit((c) => c.copyWith(percentColor: v));

  /// Global icon colour: applies to every icon, so per-icon colour overrides are reset.
  void setIconColor(Color v) => _edit((c) => c.copyWith(iconColor: v, iconColors: const {}));

  void setBackgroundColor(Color v) => _edit((c) => c.copyWith(backgroundColor: v, clearBackground: true));
  void selectBackground(CatalogItem item) =>
      _edit((c) => c.copyWith(backgroundId: item.id, clearBackgroundColor: true));
  void useDefaultSky() => _edit((c) => c.copyWith(clearBackground: true, clearBackgroundColor: true));

  /// Opens the icon's own screen on a copy of the draft; ✓ there returns the edited config.
  /// Opened by tapping a battery / emoji / background item ("battery details") vs. from the Customize card
  /// ("Status bar custom"): the bottom ad differs (big native vs. expanded banner).
  bool get openedWithItem {
    final args = Get.arguments;
    return args is Map && args['itemId'] is String;
  }

  /// Battery → See more: the full category page (same screen Home's View More opens) in pick mode. Tapping any
  /// battery there closes it and returns the id here; Back without a pick changes nothing.
  Future<void> openBatteryDetails() async {
    final id = await Get.toNamed(
      Routes.category,
      arguments: {'categoryId': batteryTab.value, 'pick': true, 'selectedId': draft.value.batteryId},
    );
    if (id is! String || isClosed) return;
    final item = MockCatalog.byId(id);
    if (item == null || item.kind != ItemKind.battery) return;
    final changedTab = batteryTab.value != item.categoryId;
    selectBattery(item);
    _selectBatteryTabFor(item.id); // switches the tab and expands the grid if the pick is beyond the first tiles
    expanded.add(EditorSection.battery);
    if (changedTab) nativeAdSelection.value = 'battery:${item.categoryId}';
  }

  /// Theme → See More: interstitial (count-wise `int_bg`), then the full background list; picks come back here.
  Future<void> openBackgrounds() async {
    await AdService.maybe?.showCountedInterstitial(AdKey.interstitialBackground);
    final id = await Get.toNamed(Routes.backgrounds, arguments: {'selectedId': draft.value.backgroundId});
    if (isClosed) return;
    // The returning editor consumes an unseen Backgrounds cache/preload of the same media layout first.
    nativeAdRevision.value++;
    if (id is! String) return;
    final item = MockCatalog.byId(id);
    if (item != null) selectBackground(item);
  }

  Future<void> openIcon(StatusIcon icon) async {
    // Customize Icon: only the 2nd tile tap of the session shows an interstitial (static).
    await AdService.maybe?.showCountedInterstitial(AdKey.interstitialIcon, mode: CountMode.secondOnly);
    final result = await Get.toNamed(Routes.iconSettings, arguments: {'icon': icon, 'config': draft.value});
    if (result is StatusBarConfig) draft.value = result;
    if (!isClosed) nativeAdRevision.value++;
  }

  // ── Apply / back ────────────────────────────────────────────────────────
  bool get hasChanges => draft.value != _applied;

  Future<void> apply() async {
    if (applying.value) return;
    applying.value = true;
    try {
      final c = draft.value;
      final ids = [c.batteryId, c.emojiId, c.backgroundId, if (c.animationEnabled) c.animationId].whereType<String>();
      final state = AppStateService.to;
      for (final id in ids) {
        final item = MockCatalog.byId(id);
        if (item == null || !state.isLocked(item)) continue;
        if (!await ensureUnlocked(item)) return;
      }
      if (!await applyStatusBarConfig(draft.value)) return;
      await AppReviewService.maybe?.recordBatteryApplied();
      showAppToast(AppStrings.appliedSuccess);
      Get.back();
      showHideAppsSheet();
    } finally {
      applying.value = false;
    }
  }

  /// Header back / system back. Asks before dropping unapplied edits.
  Future<void> onBackPressed() async {
    if (!hasChanges) {
      Get.back();
      return;
    }
    final discard = await Get.dialog<bool>(const DiscardDialog());
    if (discard == true) Get.back();
  }
}
