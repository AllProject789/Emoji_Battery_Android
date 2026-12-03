import 'package:get/get.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/overlay_service.dart';
import '../../../model/gesture_config.dart';

class GestureController extends GetxController {
  final config = StorageService.gestures.obs;
  final apps = <Map<String, String>>[].obs;
  final loading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadApps();
  }

  Future<void> loadApps() async {
    loading.value = true;
    apps.assignAll(await OverlayService.launchableApps());
    loading.value = false;
  }

  String? appName(String gesture) {
    final package = config.value.app(gesture);
    for (final app in apps) {
      if (app['package'] == package) return app['label'];
    }
    return null;
  }

  Future<void> save(GestureConfig next) async {
    config.value = next;
    await StorageService.setGestures(next);
    await OverlayService.setGestures(next);
  }
}
