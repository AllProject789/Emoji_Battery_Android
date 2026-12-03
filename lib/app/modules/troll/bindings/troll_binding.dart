import 'package:get/get.dart';

import '../controllers/troll_controller.dart';

class TrollBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TrollController>(() => TrollController());
  }
}
