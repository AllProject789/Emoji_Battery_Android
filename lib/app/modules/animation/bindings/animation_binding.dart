import 'package:get/get.dart';

import '../controllers/animation_controller.dart';

class AnimationFxBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AnimationFxController>(() => AnimationFxController());
  }
}
