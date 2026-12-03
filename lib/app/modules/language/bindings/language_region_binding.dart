import 'package:get/get.dart';

import '../controllers/language_region_controller.dart';

class LanguageRegionBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => LanguageRegionController());
}
