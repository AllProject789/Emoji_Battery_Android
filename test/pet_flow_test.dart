import 'package:battery_customize/app/Widgets/custom_btn.dart';
import 'package:battery_customize/app/Widgets/item_card.dart';
import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/app_strings.dart';
import 'package:battery_customize/app/data/asset_index.dart';
import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/ad_service.dart';
import 'package:battery_customize/app/data/pet_strings.dart';
import 'package:battery_customize/app/data/services/overlay_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/model/status_bar_config.dart';
import 'package:battery_customize/app/modules/pet/bindings/pet_binding.dart';
import 'package:battery_customize/app/modules/pet/controllers/pet_controller.dart';
import 'package:battery_customize/app/modules/pet/views/pet_library_view.dart';
import 'package:battery_customize/app/modules/pet/views/pet_view.dart';
import 'package:battery_customize/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _GrantedState extends AppStateService {
  @override
  Future<void> refreshPermission() async => permissionGranted.value = true;
}

class _RewardAds extends AdService {
  AdOutcome outcome = AdOutcome.earned;
  int requests = 0;

  @override
  bool get canShow => true;

  @override
  Future<AdOutcome> showRewarded({Duration wait = const Duration(seconds: 6)}) async {
    requests++;
    return outcome;
  }
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));
}

void main() {
  late AppStateService state;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    await AssetIndex.init();
    state = Get.put<AppStateService>(_GrantedState());
  });
  tearDown(() {
    Get.delete<AdService>(force: true);
    Get.reset();
  });

  test('selection is a draft, caps at six unlocked positions and supports replacement', () async {
    await StorageService.setUnlockedPetPositions({0, 1, 2, 3, 4, 5});
    expect(MockCatalog.petCategories.map((category) => category.id), contains('christmas'));
    expect(MockCatalog.petCategories.map((category) => category.id), isNot(contains('cute')));
    expect(MockCatalog.pets('christmas'), hasLength(18));
    final retired = MockCatalog.pets('cute').first;
    expect(MockCatalog.byId(retired.id)?.assetPath, retired.assetPath);
    final controller = PetController()..onInit();
    final items = [for (final category in controller.categories) ...MockCatalog.pets(category.id)];
    expect(items.length, greaterThan(6));
    final applied = state.config.value;
    for (final item in items.take(7)) {
      await controller.add(item);
    }
    expect(controller.pets, items.take(6).map((item) => item.id).toList());
    expect(state.config.value, applied);
    await controller.add(items.first); // Tapping a selected pet removes it.
    await controller.add(items[6]);
    expect(controller.pets, hasLength(6));
    expect(controller.pets, isNot(contains(items.first.id)));
    expect(controller.pets.last, items[6].id);
    controller.setSize(120);
    expect(state.config.value, applied);
    expect(controller.size, 120);
  });

  test('all bundled pets resolve to native art and complete sprite poses; OFF sends no pets', () {
    const poses = [1, 2, 3, 10, 11, 18, 19, 38, 39, 40, 41, 42];
    for (final category in MockCatalog.petCategories) {
      for (final item in MockCatalog.pets(category.id)) {
        final config = StatusBarConfig(petsEnabled: true, pets: [item.id], petSizeDp: 120);
        final payload = OverlayService.buildPayload(config);
        final pets = payload['pets'] as List;
        expect(pets, hasLength(1), reason: item.id);
        final pet = pets.single as Map;
        expect(pet['asset'], item.assetPath);
        expect((payload['config'] as Map)['petSizeDp'], 120);
        final base = pet['frames'] as String?;
        if (base != null) {
          final dir = base.substring(0, base.lastIndexOf('/') + 1);
          for (final pose in poses) {
            expect(AssetIndex.imagesIn(dir), contains('$base$pose.webp'), reason: item.id);
          }
        }
        expect(OverlayService.buildPayload(config.copyWith(petsEnabled: false))['pets'], isEmpty);
      }
    }
  });

  Future<void> openPet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(
          initialRoute: '/pet-test-home',
          getPages: [
            GetPage(
              name: '/pet-test-home',
              page: () => Scaffold(
                body: TextButton(onPressed: () => Get.toNamed(Routes.pet), child: const Text('Open pets')),
              ),
            ),
            GetPage(name: Routes.pet, page: () => const PetView(), binding: PetBinding()),
            GetPage(name: Routes.petLibrary, page: () => const PetLibraryView()),
          ],
        ),
      ),
    );
    await _pump(tester);
    await tester.tap(find.text('Open pets'));
    await _pump(tester);
  }

  testWidgets('only first position is free, Add opens library, size card is absent', (tester) async {
    await openPet(tester);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(5));
    expect(find.byType(Slider), findsNothing);
    expect(find.text(PetStrings.size), findsNothing);
    final gap =
        tester.getTopLeft(find.text(PetStrings.addSlot)).dy - tester.getBottomLeft(find.byIcon(Icons.add_rounded)).dy;
    expect(gap, lessThan(12));
    await tester.tap(find.byKey(const ValueKey('pet-position-0')));
    await _pump(tester);
    expect(Get.currentRoute, Routes.petLibrary);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('locked position needs an earned reward and survives controller/storage reload', (tester) async {
    final ads = Get.put<AdService>(_RewardAds()) as _RewardAds;
    await openPet(tester);
    var controller = Get.find<PetController>();
    const position = ValueKey('pet-position-4');
    await tester.tap(find.byKey(position));
    await _pump(tester);
    expect(find.text(PetStrings.unlockPosition), findsOneWidget);
    await tester.tap(find.text(AppStrings.getAllStyles));
    await _pump(tester);
    expect(controller.availablePositions, [0]);
    Get.back();
    await _pump(tester);
    expect(StorageService.unlockedPetPositions, {0});
    for (final outcome in [AdOutcome.dismissed, AdOutcome.unavailable]) {
      ads.outcome = outcome;
      await tester.tap(find.byKey(position));
      await _pump(tester);
      await tester.tap(find.text(AppStrings.getItFree));
      await _pump(tester);
      expect(Get.isBottomSheetOpen, isTrue);
      expect(controller.isPositionUnlocked(4), isFalse);
      expect(StorageService.unlockedPetPositions, {0});
      Get.back();
      await _pump(tester);
    }
    ads.outcome = AdOutcome.earned;
    await tester.tap(find.byKey(position));
    await _pump(tester);
    await tester.tap(find.text(AppStrings.getItFree));
    await _pump(tester);
    expect(Get.isBottomSheetOpen, isNot(true));
    expect(controller.availablePositions, [0, 4]);
    expect(StorageService.unlockedPetPositions, {0, 4});
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(4));
    await controller.add(controller.library[0]);
    await controller.add(controller.library[1]);
    // Adding after unlocking position 4 fills that position, without granting position 1.
    await state.applyConfig(controller.draft.value);
    Get.back();
    await _pump(tester);
    await StorageService.init();
    await tester.tap(find.text('Open pets'));
    await _pump(tester);
    controller = Get.find<PetController>();
    expect(controller.availablePositions, [0, 4]);
    expect(controller.pets, hasLength(2));
    expect(controller.isPositionUnlocked(1), isFalse);
    expect(ads.requests, 3);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('library cannot add beyond unlocked capacity without a reward', (tester) async {
    final ads = Get.put<AdService>(_RewardAds()) as _RewardAds;
    await openPet(tester);
    await tester.tap(find.byKey(const ValueKey('pet-position-0')));
    await _pump(tester);
    final tiles = find.byType(ItemCard);
    await tester.tap(tiles.at(0));
    await _pump(tester);
    final controller = Get.find<PetController>();
    expect(controller.pets, hasLength(1));
    await tester.tap(tiles.at(1));
    await _pump(tester);
    expect(find.text(PetStrings.unlockPosition), findsOneWidget);
    expect(controller.pets, hasLength(1));
    Get.back();
    await _pump(tester);
    expect(controller.pets, hasLength(1));
    await tester.tap(tiles.at(1));
    await _pump(tester);
    await tester.tap(find.text(AppStrings.getItFree));
    await _pump(tester);
    expect(controller.pets, hasLength(2));
    expect(StorageService.unlockedPetPositions, {0, 1});
    expect(ads.requests, 1);
    expect(state.config.value.pets, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('old selections do not grant unpaid positions or change applied pets before Apply', () {
    state.config.value = StatusBarConfig(pets: MockCatalog.pets('christmas').take(3).map((pet) => pet.id).toList());
    final controller = PetController()..onInit();
    expect(controller.availablePositions, [0]);
    expect(StorageService.unlockedPetPositions, {0});
    expect(controller.pets, hasLength(1));
    expect(state.config.value.pets, hasLength(3));
  });

  testWidgets('View More shares selection, back discards draft, and pet ad/Apply stay pinned', (tester) async {
    await openPet(tester);
    final controller = Get.find<PetController>();
    final ad = find.byWidgetPredicate((w) => w is NativeAdCard && w.placement == AdKey.nativePet);
    final apply = find.text(AppStrings.apply);
    final adBounds = tester.getRect(ad);
    final applyBounds = tester.getRect(apply);
    expect(adBounds.bottom, lessThan(applyBounds.top));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -650));
    await _pump(tester);
    expect(tester.getRect(ad), adBounds);
    expect(tester.getRect(apply), applyBounds);
    await tester.tap(find.byType(ViewMorePill));
    await _pump(tester);
    expect(Get.currentRoute, Routes.petLibrary);
    expect(Get.find<PetController>(), same(controller));
    final tile = find.byType(ItemCard).first;
    final item = tester.widget<ItemCard>(tile).item;
    await tester.tap(tile);
    await _pump(tester);
    expect(controller.pets, [item.id]);
    expect(state.config.value.pets, isEmpty);
    Get.back();
    await _pump(tester);
    expect(controller.pets, [item.id]);
    Get.back();
    await _pump(tester);
    await tester.tap(find.text('Open pets'));
    await _pump(tester);
    expect(Get.find<PetController>().pets, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Apply cancel preserves saved pets; successful Apply persists selection/size and returns', (
    tester,
  ) async {
    await openPet(tester);
    final controller = Get.find<PetController>();
    final item = controller.library.first;
    controller.add(item);
    controller.setSize(96);
    await _pump(tester);
    await tester.tap(find.text(AppStrings.apply));
    await _pump(tester);
    expect(find.text(AppStrings.unlockTitle), findsOneWidget);
    Get.back(result: false);
    await _pump(tester);
    expect(state.config.value.pets, isEmpty);
    expect(Get.currentRoute, Routes.pet);
    await tester.tap(find.text(AppStrings.apply));
    await _pump(tester);
    await tester.tap(find.text(AppStrings.getItFree));
    await tester.pump(const Duration(milliseconds: 1600));
    await _pump(tester);
    expect(Get.currentRoute, '/pet-test-home');
    expect(StorageService.statusBarConfig.pets, [item.id]);
    expect(StorageService.statusBarConfig.petsEnabled, isTrue);
    expect(StorageService.statusBarConfig.petSizeDp, 96);
    expect(state.overlayOn.value, isTrue);
    await tester.tap(find.text('Open pets'));
    await _pump(tester);
    expect(Get.find<PetController>().pets, [item.id]);
    expect(Get.find<PetController>().size, 96);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
