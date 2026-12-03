import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/model/status_bar_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppStateService state;

  setUp(() async {
    Get.reset();
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    state = Get.put(AppStateService());
  });

  tearDown(Get.reset);

  test('turning the switch ON with nothing applied is refused (a toast tells the user to apply first)', () {
    expect(state.nothingApplied, isTrue);
    state.toggleOverlay(true);
    expect(state.overlayOn.value, isFalse, reason: 'The switch stays off: enabling would show nothing');
    expect(StorageService.overlayOn, isFalse);
  });

  test('after something is applied the switch turns on and off normally', () async {
    await state.applyConfig(const StatusBarConfig().copyWith(trollEnabled: true));
    expect(state.nothingApplied, isFalse);
    state.toggleOverlay(true);
    expect(state.overlayOn.value, isTrue);
    state.toggleOverlay(false);
    expect(state.overlayOn.value, isFalse);
  });

  test('turning OFF always works, and Apply still enables the overlay directly', () {
    state.setOverlayOn(true); // what Apply does
    expect(state.overlayOn.value, isTrue);
    state.toggleOverlay(false);
    expect(state.overlayOn.value, isFalse);
  });
}
