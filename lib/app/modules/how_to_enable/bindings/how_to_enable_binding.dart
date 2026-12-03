import 'package:get/get.dart';

import '../controllers/how_to_enable_controller.dart';

class HowToEnableBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HowToEnableController>(() => HowToEnableController());
  }
}
