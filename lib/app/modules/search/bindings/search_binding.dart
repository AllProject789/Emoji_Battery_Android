import 'package:get/get.dart';

import '../controllers/search_controller.dart';

class TemplateSearchBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TemplateSearchController>(() => TemplateSearchController());
  }
}
