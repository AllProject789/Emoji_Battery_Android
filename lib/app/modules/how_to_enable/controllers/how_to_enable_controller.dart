import 'package:get/get.dart';

import '../../../data/services/app_state_service.dart';
import '../../../routes/app_pages.dart';
import '../../main/controllers/main_controller.dart';

/// "How to enable" guide. Go to Setting opens Android Accessibility settings; when the user
/// comes back with the service on (AppStateService re-checks on resume and shows the toast),
/// the guide closes itself.
class HowToEnableController extends GetxController {
  late final Worker _granted;

  @override
  void onInit() {
    super.onInit();
    _granted = ever<bool>(AppStateService.to.permissionGranted, (on) {
      if (on && Get.currentRoute == Routes.howToEnable) Get.back();
    });
  }

  /// First-run flow only (argument from MainShellController): after opening Settings, leave the guide so the user
  /// returns to Home. Apply's flow keeps the guide open — it waits here for the grant.
  bool get _homeOnSettings {
    final args = Get.arguments;
    return args is Map && args[MainShellController.homeOnSettingsArg] == true;
  }

  Future<void> openSettings() async {
    final leave = _homeOnSettings;
    // First-run flow: no "enabled" / "turn it on" toast when they come back to Home.
    await AppStateService.to.requestPermission(announce: !leave);
    if (leave && Get.currentRoute == Routes.howToEnable) Get.back();
  }

  @override
  void onClose() {
    _granted.dispose();
    super.onClose();
  }
}
