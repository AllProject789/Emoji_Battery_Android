import 'package:get/get.dart';
import '../controllers/gesture_controller.dart';

class GestureBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut<GestureController>(() => GestureController());
}
