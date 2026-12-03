import 'package:get/get.dart';

import '../../customize/controllers/customize_controller.dart';
import '../../home/controllers/home_controller.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/main_controller.dart';

/// The shell hosts 3 tabs (Home / Customize / Setting) — their controllers
/// live as long as the shell does.
class MainShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MainShellController>(() => MainShellController());
    Get.lazyPut<HomeController>(() => HomeController());
    Get.lazyPut<CustomizeController>(() => CustomizeController());
    Get.lazyPut<SettingsController>(() => SettingsController());
  }
}
