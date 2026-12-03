import 'package:get/get.dart';

import '../../../Widgets/unlock_sheet.dart';
import '../../../data/services/ad_service.dart';
import '../../../model/catalog_item.dart';
import '../../../routes/app_pages.dart';

/// Shared item tap (Home rows, View More, Search, Favourites):
/// unlock check → editor with the item preselected.
Future<void> openCatalogItem(CatalogItem item, {BatteryTapSource? batteryTapSource}) async {
  if (!await ensureUnlocked(item)) return;
  if (batteryTapSource != null) await AdService.maybe?.showBatteryTapInterstitial(batteryTapSource);
  Get.toNamed(Routes.editor, arguments: {'itemId': item.id});
}
