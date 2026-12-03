import 'package:get/get.dart';

import '../../../data/services/app_state_service.dart';
import '../../../data/services/overlay_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/settings_strings.dart';
import '../../../helper/app_toast.dart';

/// An installed launcher app (real label + package; icon loaded lazily via [AppIcon]).
class InstalledApp {
  const InstalledApp(this.name, this.packageName);
  final String name;
  final String packageName;
}

/// Not-Allowed Apps: apps where the emoji battery overlay hides itself.
class NotAllowedController extends GetxController {
  /// Real installed apps (from the native launcher query), sorted by name.
  final RxList<InstalledApp> apps = <InstalledApp>[].obs;
  final RxBool loading = true.obs;

  /// Selected package names (hidden-in apps).
  final RxSet<String> selected = <String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    selected.addAll(StorageService.notAllowedApps);
    _load();
  }

  static const _ownPackage = 'com.emoji.battery.and.icon.changer';

  Future<void> _load() async {
    try {
      final list = await OverlayService.launchableApps();
      apps.assignAll([
        for (final a in list)
          if (a['package'] != _ownPackage) InstalledApp(a['label'] ?? a['package']!, a['package']!),
      ]);
    } finally {
      loading.value = false;
    }
  }

  bool isOn(InstalledApp app) => selected.contains(app.packageName);

  void toggle(InstalledApp app, bool on) => on ? selected.add(app.packageName) : selected.remove(app.packageName);

  Future<void> save() async {
    await AppStateService.to.setNotAllowedApps(selected.toSet()); // prefs + native overlay
    showAppToast(SettingsStrings.saved);
    Get.back();
  }
}
