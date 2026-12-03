import 'dart:async';

import 'package:get/get.dart';

import '../../../data/ad_keys.dart';
import '../../../data/mock_catalog.dart';
import '../../../data/services/ad_service.dart';
import '../../../model/catalog_item.dart';
import '../../../routes/app_pages.dart';
import '../widgets/open_item.dart';

/// Home tab: category sections with horizontal battery rows.
class HomeController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    final ads = AdService.maybe;
    if (ads != null) unawaited(ads.preloadNative(AdKey.nativeUnlock));
  }

  final List<Category> categories = MockCatalog.categories;

  late final Map<String, List<CatalogItem>> batteriesByCategory = {
    for (final c in categories) c.id: MockCatalog.batteries(c.id),
  };

  void openCategory(String categoryId) async {
    await AdService.maybe?.showCountedInterstitial(AdKey.interstitialHome);
    Get.toNamed(Routes.category, arguments: {'categoryId': categoryId});
  }

  Future<void> openItem(CatalogItem item) => openCatalogItem(item, batteryTapSource: BatteryTapSource.home);

  Future<void> _go(String route) async {
    await AdService.maybe?.showCountedInterstitial(AdKey.interstitialHome); // count-wise (`int_home_count`), no preload
    Get.toNamed(route);
  }

  void openStickers() => _go(Routes.sticker);
  void openPet() => _go(Routes.pet);

  void openDynamicIsland() => _go(Routes.island);
  void openEditor() => _go(Routes.editor);
}
