import 'package:get/get.dart';

import '../controllers/icon_settings_controller.dart';

class IconSettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<IconSettingsController>(() => IconSettingsController());
  }
}
