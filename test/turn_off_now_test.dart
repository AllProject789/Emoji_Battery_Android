import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/model/status_bar_config.dart';
import 'package:battery_customize/app/modules/animation/controllers/animation_controller.dart';
import 'package:battery_customize/app/modules/notch/controllers/notch_controller.dart';
import 'package:battery_customize/app/modules/pet/controllers/pet_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeState extends AppStateService {
  final saved = <StatusBarConfig>[];
  @override
  Future<void> applyConfig(StatusBarConfig next) async {
    config.value = next;
    saved.add(next);
  }
}

/// Switching a feature OFF applies instantly (no Apply, no ad sheet); turning ON only edits the draft.
void main() {
  late _FakeState state;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    state = _FakeState();
  });
  tearDown(() => Get.reset());

  test('Animation switch off applies instantly, switch on waits for Apply', () async {
    Get.put<AppStateService>(state);
    state.config.value = const StatusBarConfig(animationEnabled: true, animationId: 'anim_01');
    final c = AnimationFxController()..onInit();
    c.setEnabled(false);
    await Future<void>.delayed(Duration.zero);
    expect(state.saved.single.animationEnabled, isFalse);
    expect(Get.isBottomSheetOpen, isNot(true));
    c.setEnabled(true);
    await Future<void>.delayed(Duration.zero);
    expect(state.saved, hasLength(1)); // nothing applied until Apply (which shows the ad sheet)
    expect(c.enabled, isTrue);
  });

  test('Notch and Pets switch off applies instantly; nothing happens if it was never applied', () async {
    Get.put<AppStateService>(state);
    state.config.value = const StatusBarConfig(
      notchEnabled: true,
      notchId: 'notch_01',
      petsEnabled: true,
      pets: ['pet_cute_anim_01'],
    );
    NotchController()
      ..onInit()
      ..setEnabled(false);
    PetController()
      ..onInit()
      ..setEnabled(false);
    await Future<void>.delayed(Duration.zero);
    expect(state.config.value.notchEnabled, isFalse);
    expect(state.config.value.petsEnabled, isFalse);
    final applies = state.saved.length;
    // Already off in the applied config → switching off again changes nothing.
    PetController()
      ..onInit()
      ..setEnabled(false);
    await Future<void>.delayed(Duration.zero);
    expect(state.saved.length, applies);
  });
}
