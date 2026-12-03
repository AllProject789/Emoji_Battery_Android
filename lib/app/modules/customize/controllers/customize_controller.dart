import 'package:get/get.dart';

import '../../../data/ad_keys.dart';
import '../../../data/services/ad_service.dart';
import '../../../routes/app_pages.dart';

/// Customize tab (inside the main shell). Registered by MainShellBinding.
/// Every card shares one interstitial counter (`int_custom`): the first tap always, then every N-th
/// (`int_custom_count`, e.g. 2 → taps 1, 3, 5…).
class CustomizeController extends GetxController {
  Future<void> _go(String route) async {
    await AdService.maybe?.showCountedInterstitial(AdKey.interstitialCustomize, mode: CountMode.firstThenEveryNth);
    Get.toNamed(route);
  }

  void openEditor() => _go(Routes.editor);
  void openNotch() => _go(Routes.notch);
  void openAnimation() => _go(Routes.animation);
  void openTroll() => _go(Routes.troll);
  void openStickers() => _go(Routes.sticker);
}
