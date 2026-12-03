import 'package:get/get.dart';

import '../controllers/not_allowed_controller.dart';

class NotAllowedBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NotAllowedController>(() => NotAllowedController());
  }
}
