import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../Widgets/unlock_sheet.dart';
import '../../../data/app_strings.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/pet_strings.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../routes/app_pages.dart';
import '../../../helper/app_toast.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../permission/apply_status_bar_config.dart';

/// Pet On Screen (reference "Get Your Pet"): master switch, up to 6 pet slots, pet library by category.
/// Draft until Apply; the native overlay walks the pets along the bottom of the screen.
class PetController extends GetxController {
  final categories = MockCatalog.petCategories;
  late final RxString tab = categories.first.id.obs;
  late final Rx<StatusBarConfig> draft;
  final unlockedPositions = <int>{0}.obs;
  bool _unlocking = false;
  bool _adding = false;

  List<int> get availablePositions => AppStateService.to.isPremium.value
      ? List.generate(StatusBarConfig.maxPets, (index) => index)
      : unlockedPositions.toList();

  bool isPositionUnlocked(int index) => availablePositions.contains(index);

  Future<void> openPosition(int index) async {
    if (index < 0 || index >= StatusBarConfig.maxPets) return;
    if (!isPositionUnlocked(index)) {
      await unlockPosition(index);
      return;
    }
    Get.toNamed(Routes.petLibrary);
  }

  Future<bool> unlockPosition(int index) async {
    if (index < 0 || index >= StatusBarConfig.maxPets || _unlocking) return false;
    if (isPositionUnlocked(index)) return true;
    _unlocking = true;
    try {
      final earned = await Get.bottomSheet<bool>(
        UnlockSheet(title: PetStrings.unlockPosition, requireReward: true),
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
      );
      if (earned != true || isClosed) return false;
      final next = {...unlockedPositions, index};
      await StorageService.setUnlockedPetPositions(next);
      if (isClosed) return false;
      unlockedPositions.assignAll(next);
      return true;
    } finally {
      _unlocking = false;
    }
  }

  List<CatalogItem> get library => MockCatalog.pets(tab.value);
  List<String> get pets => draft.value.pets;
  bool get enabled => draft.value.petsEnabled;
  double get size => draft.value.petSizeDp;

  static const minSize = 48.0;
  static const maxSize = 120.0;

  @override
  void onInit() {
    super.onInit();
    final applied = AppStateService.to.config.value;
    final positions = StorageService.unlockedPetPositions;
    if (!StorageService.hasStoredPetPositions) StorageService.setUnlockedPetPositions(positions);
    unlockedPositions.assignAll(positions);
    // First visit: switch on so picking a pet + Apply just works.
    draft = applied
        .copyWith(
          pets: applied.pets.take(availablePositions.length).toList(),
          petsEnabled: applied.pets.isEmpty || applied.petsEnabled,
        )
        .obs;
  }

  void selectTab(String id) => tab.value = id;

  void setEnabled(bool v) {
    draft.value = draft.value.copyWith(petsEnabled: v);
    if (!v) AppStateService.to.turnOffNow((c) => c.copyWith(petsEnabled: false));
  }

  void setSize(double v) => draft.value = draft.value.copyWith(petSizeDp: v);

  bool isAdded(CatalogItem item) => pets.contains(item.id);

  /// Both library entry points enforce the same saved position capacity.
  Future<void> add(CatalogItem item) async {
    if (_adding || _unlocking) return;
    if (isAdded(item)) {
      remove(pets.indexOf(item.id));
      return;
    }
    if (pets.length >= StatusBarConfig.maxPets) {
      showAppToast(PetStrings.full);
      return;
    }
    _adding = true;
    try {
      if (pets.length >= availablePositions.length) {
        final next = List.generate(
          StatusBarConfig.maxPets,
          (index) => index,
        ).firstWhere((index) => !isPositionUnlocked(index));
        if (!await unlockPosition(next) || isClosed) return;
      }
      HapticFeedback.selectionClick();
      draft.value = draft.value.copyWith(pets: [...pets, item.id], petsEnabled: true);
    } finally {
      _adding = false;
    }
  }

  void remove(int i) {
    if (i < 0 || i >= pets.length) return;
    draft.value = draft.value.copyWith(pets: [...pets]..removeAt(i));
  }

  Future<void> apply() async {
    if (enabled) {
      for (final id in pets) {
        final item = MockCatalog.byId(id);
        if (item != null && !await ensureUnlocked(item)) return;
      }
    }
    if (!await applyStatusBarConfig(draft.value)) return;
    showAppToast(AppStrings.appliedSuccess);
    Get.back();
  }
}
