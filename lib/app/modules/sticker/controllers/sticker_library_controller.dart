import 'package:get/get.dart';

import '../../../data/mock_catalog.dart';
import '../../../data/sticker_strings.dart';
import '../../../helper/app_toast.dart';
import '../../../model/catalog_item.dart';

/// "View More" sticker grid. args: `{'max': int, 'categoryId': String}`; pops with the picked ids on ✓.
class StickerLibraryController extends GetxController {
  final categories = MockCatalog.stickerCategories;
  late final RxString tab;
  late final int max;
  final RxList<String> picked = <String>[].obs;

  List<CatalogItem> get items => MockCatalog.stickers(tab.value);

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments is Map ? Get.arguments as Map : const {};
    max = args['max'] is int ? args['max'] as int : 5;
    final requested = args['categoryId'];
    tab = (categories.any((category) => category.id == requested) ? requested as String : categories.first.id).obs;
  }

  void selectTab(String id) {
    if (categories.any((category) => category.id == id)) tab.value = id;
  }

  void toggle(CatalogItem item) {
    if (picked.remove(item.id)) return;
    if (picked.length >= max) {
      showAppToast(StickerStrings.maxReached);
      return;
    }
    picked.add(item.id);
  }

  void confirm() => Get.back(result: picked.toList());
}
