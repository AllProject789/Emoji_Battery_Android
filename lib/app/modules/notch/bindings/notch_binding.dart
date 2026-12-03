import 'package:get/get.dart';

import '../controllers/notch_controller.dart';

class NotchBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NotchController>(() => NotchController());
  }
}
