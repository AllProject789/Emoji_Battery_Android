import 'package:get/get.dart';

import '../../../data/mock_catalog.dart';
import '../../../data/services/ad_service.dart';
import '../../../model/catalog_item.dart';
import '../../home/widgets/open_item.dart';

/// View More: one category's batteries, switchable via the chip row.
/// args: `{'categoryId': 'trending'}`; optional `{'pick': true, 'selectedId': id}` = opened from the editor's battery
/// "See more": tapping an item pops with its id (back to the editor) instead of opening a new editor.
class CategoryController extends GetxController {
  final List<Category> categories = MockCatalog.categories;
  late final RxString categoryId;
  bool pick = false;
  String? selectedId;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    final id = args is Map ? args['categoryId'] as String? : null;
    pick = args is Map && args['pick'] == true;
    selectedId = args is Map ? args['selectedId'] as String? : null;
    final valid = categories.any((c) => c.id == id);
    categoryId = (valid ? id! : categories.first.id).obs;
  }

  Category get category => categories.firstWhere((c) => c.id == categoryId.value);

  List<CatalogItem> get items => MockCatalog.batteries(categoryId.value);

  void select(String id) => categoryId.value = id;

  /// Shares Home's battery counter, with the first View More battery tap skipped once per session.
  Future<void> openItem(CatalogItem item) async {
    if (!pick) return openCatalogItem(item, batteryTapSource: BatteryTapSource.viewMore);
    // Editor flow: same count-wise interstitial, then back to the editor with the pick (lock check happens at Apply).
    await AdService.maybe?.showBatteryTapInterstitial(BatteryTapSource.viewMore);
    Get.back(result: item.id);
  }
}
