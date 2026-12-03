import 'package:get/get.dart';

import '../../../data/mock_catalog.dart';
import '../../../data/services/app_state_service.dart';
import '../../../model/catalog_item.dart';
import '../../home/widgets/open_item.dart';

/// Favourites: items the user ♡'d (AppStateService.favorites).
class FavoritesController extends GetxController {
  RxSet<String> get favoriteIds => AppStateService.to.favorites;

  /// Current favourites resolved to catalog items (unknown ids skipped).
  List<CatalogItem> get items => [for (final id in favoriteIds) ?MockCatalog.byId(id)];

  Future<void> openItem(CatalogItem item) => openCatalogItem(item);
}
