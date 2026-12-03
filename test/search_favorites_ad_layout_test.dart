import 'package:battery_customize/app/Widgets/native_ad_card.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:battery_customize/app/data/services/app_state_service.dart';
import 'package:battery_customize/app/data/services/storage_service.dart';
import 'package:battery_customize/app/modules/favorites/controllers/favorites_controller.dart';
import 'package:battery_customize/app/modules/favorites/views/favorites_view.dart';
import 'package:battery_customize/app/modules/search/controllers/search_controller.dart';
import 'package:battery_customize/app/modules/search/views/search_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppStateService state;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    state = Get.put(AppStateService(), permanent: true);
  });
  tearDown(() => Get.reset());

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => GetMaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect footer(WidgetTester tester, AdKey placement) {
    final ad = find.byType(NativeAdCard);
    expect(ad, findsOneWidget);
    final widget = tester.widget<NativeAdCard>(ad);
    expect(widget.placement, placement);
    expect(widget.placement.nativeStyle, AdKey.nativeHome.nativeStyle);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(find.descendant(of: find.byWidget(scaffold.bottomNavigationBar!), matching: ad), findsOneWidget);
    final bounds = tester.getRect(ad);
    expect(bounds.bottom, lessThanOrEqualTo(640));
    return bounds;
  }

  testWidgets('Search keeps one Home-style footer through discover, results and no results', (tester) async {
    final controller = Get.put(TemplateSearchController(), permanent: true);
    await open(tester, const TemplateSearchView());
    final bounds = footer(tester, AdKey.nativeSearch);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(footer(tester, AdKey.nativeSearch), bounds);
    controller.onChanged('no_such_battery_123456');
    await tester.pumpAndSettle();
    expect(controller.results, isEmpty);
    expect(footer(tester, AdKey.nativeSearch), bounds);
    controller.onChanged(MockCatalog.categories.first.id);
    await tester.pumpAndSettle();
    expect(controller.results, isNotEmpty);
    expect(footer(tester, AdKey.nativeSearch), bounds);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Favorites keeps its Home-style footer with and without saved items', (tester) async {
    Get.put(FavoritesController(), permanent: true);
    await open(tester, const FavoritesView());
    final bounds = footer(tester, AdKey.nativeFavorites);
    final item = MockCatalog.batteries(MockCatalog.categories.first.id).first;
    state.favorites.add(item.id);
    await tester.pumpAndSettle();
    expect(find.byType(AnimatedGrid), findsOneWidget);
    expect(footer(tester, AdKey.nativeFavorites), bounds);
    state.favorites.clear();
    await tester.pumpAndSettle();
    expect(find.byType(AnimatedGrid), findsNothing);
    expect(footer(tester, AdKey.nativeFavorites), bounds);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
