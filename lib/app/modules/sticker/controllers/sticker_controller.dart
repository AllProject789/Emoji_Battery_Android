import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../data/app_strings.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/overlay_service.dart';
import '../../../data/sticker_strings.dart';
import '../../../helper/app_toast.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../../routes/app_pages.dart';
import '../../permission/apply_status_bar_config.dart';

/// Sticker screen (reference: Customize → Status Bar Stickers, Home → Sticker).
/// Up to 5 stickers float on the screen; each can be removed (➖) or adjusted (size / rotate / D-pad).
/// Draft until Save. While open, the native overlay hides its own stickers and this screen draws the draft.
class StickerController extends GetxController {
  final scrollController = ScrollController(keepScrollOffset: false);

  @override
  void onReady() {
    super.onReady();
    // Start with Cancel / Save visible above the compact loading ad. Later ad expansion
    // and user scrolling keep their normal behavior; do not keep forcing the position.
    if (scrollController.hasClients) {
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
    }
  }

  final categories = MockCatalog.stickerCategories;
  final RxString tab = MockCatalog.stickerCategories.first.id.obs;
  final RxnInt selected = RxnInt();
  late final Rx<StatusBarConfig> draft;

  /// Where newly added stickers land (x fraction, y dp from screen top) so they don't stack.
  static const _slots = <(double, double)>[(0.62, 120), (0.3, 150), (0.8, 180), (0.45, 210), (0.2, 120)];

  List<CatalogItem> get library => MockCatalog.stickers(tab.value);
  List<StickerPlacement> get stickers => draft.value.stickers;
  bool get enabled => draft.value.stickersEnabled;
  int get remaining => StickerPlacement.maxStickers - stickers.length;
  StickerPlacement? get selectedSticker {
    final i = selected.value;
    return i == null || i >= stickers.length ? null : stickers[i];
  }

  @override
  void onInit() {
    super.onInit();
    final applied = AppStateService.to.config.value;
    draft = applied.copyWith(stickersEnabled: applied.stickers.isEmpty || applied.stickersEnabled).obs;
    OverlayService.setStickerEditing(true);
  }

  @override
  void onClose() {
    scrollController.dispose();
    OverlayService.setStickerEditing(false);
    super.onClose();
  }

  void selectTab(String id) => tab.value = id;

  void setEnabled(bool v) {
    draft.value = draft.value.copyWith(stickersEnabled: v);
    if (!v) AppStateService.to.turnOffNow((c) => c.copyWith(stickersEnabled: false));
  }

  void add(CatalogItem item) {
    if (remaining <= 0) {
      showAppToast(StickerStrings.maxReached);
      return;
    }
    final slot = _slots[stickers.length % _slots.length];
    final list = [...stickers, StickerPlacement(id: item.id, x: slot.$1, y: slot.$2)];
    draft.value = draft.value.copyWith(stickers: list, stickersEnabled: true);
    selected.value = list.length - 1;
  }

  void remove(int i) {
    final list = [...stickers]..removeAt(i);
    draft.value = draft.value.copyWith(stickers: list);
    final s = selected.value;
    if (s == null) return;
    selected.value = s == i ? null : (s > i ? s - 1 : s);
  }

  void select(int i) => selected.value = selected.value == i ? null : i;

  void _updateSelected(StickerPlacement Function(StickerPlacement p) f) {
    final i = selected.value;
    if (i == null || i >= stickers.length) return;
    final list = [...stickers];
    list[i] = f(list[i]);
    draft.value = draft.value.copyWith(stickers: list);
  }

  void setSize(double v) => _updateSelected((p) => p.copyWith(sizeDp: v));
  void setRotation(double v) => _updateSelected((p) => p.copyWith(rotation: v));

  /// D-pad step: dx in screen-width fractions, dy in dp.
  void nudge(double dx, double dy) => _updateSelected((p) => p.copyWith(x: p.x + dx, y: p.y + dy));

  Future<void> openLibrary() async {
    if (remaining <= 0) {
      showAppToast(StickerStrings.maxReached);
      return;
    }
    final ids = await Get.toNamed(Routes.stickerLibrary, arguments: {'max': remaining, 'categoryId': tab.value});
    if (ids is! List) return;
    for (final id in ids.whereType<String>()) {
      final item = MockCatalog.byId(id);
      if (item != null) add(item);
    }
  }

  Future<void> save() async {
    if (!await applyStatusBarConfig(draft.value)) return;
    showAppToast(AppStrings.appliedSuccess);
    Get.back();
  }
}
