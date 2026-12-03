import 'package:battery_customize/app/modules/welcome_back/welcome_back_view.dart';
import 'package:battery_customize/app/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    testWidgets('Welcome Back background fills $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => const MaterialApp(home: WelcomeBackView()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final background = find.byWidgetPredicate(
        (widget) => widget is DecoratedBox && widget.decoration == const BoxDecoration(gradient: AppGradients.page),
      );
      final bounds = tester.getRect(background);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(bounds, Offset.zero & size);
      expect(tester.takeException(), isNull);
    });
  }
}
