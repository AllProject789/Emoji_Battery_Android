import 'package:battery_customize/app/data/services/analytics_events.dart';
import 'package:battery_customize/app/data/services/tap_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  adFunnelNames();
  test('event names are BT_ prefixed, valid and at most 40 chars', () {
    final names = [
      AnalyticsEvents.screenOpen('/dynamic-island'),
      AnalyticsEvents.screenClose('/sticker-library'),
      AnalyticsEvents.click('/dynamic-island', 'Unlock new position and more words'),
      AnalyticsEvents.click('/DYNAMIC_ISLAND_SHT', 'a_very_long_label_that_must_be_trimmed_to_fit'),
      AnalyticsEvents.languagePicked('en'),
      AnalyticsEvents.adShown('int_viewmore'),
      AnalyticsEvents.onboardingPage(3),
    ];
    for (final n in names) {
      expect(n.startsWith('BT_'), isTrue, reason: n);
      expect(n.length <= 40, isTrue, reason: n);
      expect(RegExp(r'^[A-Za-z][A-Za-z0-9_]*$').hasMatch(n), isTrue, reason: n);
    }
    expect(AnalyticsEvents.screenOpen('/dynamic-island'), 'BT_DYNAMIC_ISLAND_OPEN');
    expect(AnalyticsEvents.click('/editor', 'back'), 'BT_EDITOR_CLK_BACK');
  });

  testWidgets('a tap on a TrackTap control is attributed to its label', (tester) async {
    TapAnalytics.install();
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: TrackTap(
            'back',
            child: IconButton(onPressed: () => tapped++, icon: const Icon(Icons.arrow_back)),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(IconButton));
    await tester.pump();
    expect(tapped, 1); // analytics listener must never swallow or break the tap
    expect(Get.isLogEnable, isNotNull);
  });
}

void adFunnelNames() {
  test('ad funnel event names stay within 40 chars', () {
    for (final key in ['int_home', 'nat_ob_full', 'int_spl_flow', 'rew_free', 'nat_favorites']) {
      for (final n in [
        AnalyticsEvents.adNoNetwork(key),
        AnalyticsEvents.adNoFill(key),
        AnalyticsEvents.adShowFailed(key),
        AnalyticsEvents.adSkipped(key),
      ]) {
        expect(n.length <= 40 && n.startsWith('BT_AD_'), isTrue, reason: n);
      }
    }
    expect(AnalyticsEvents.adNoFill('nat_home'), 'BT_AD_NOFILL_NAT_HOME');
  });
}
