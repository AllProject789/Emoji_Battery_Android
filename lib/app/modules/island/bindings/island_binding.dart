import 'package:get/get.dart';

import '../controllers/island_controller.dart';

class IslandBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<IslandController>(() => IslandController());
  }
}
