import 'package:flutter_test/flutter_test.dart';

import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/analytics_events.dart';
import 'package:battery_customize/app/data/uninstall_strings.dart';

void main() {
  test('uninstall ad keys are ≤ 15 chars and use the Language (large) layout', () {
    expect(AdKey.nativeUninstall.key, 'nat_uninstall');
    expect(AdKey.interstitialUninstall.key, 'int_uninstall');
    for (final k in [AdKey.nativeUninstall, AdKey.interstitialUninstall]) {
      expect(k.key.length, lessThanOrEqualTo(15));
    }
    expect(AdKey.nativeUninstall.nativeStyle, NativeStyle.large);
  });

  test('every reason produces a distinct analytics event of at most 40 chars', () {
    final names = {for (final (id, _) in UninstallStrings.reasons) AnalyticsEvents.uninstallReason(id)};
    expect(names.length, UninstallStrings.reasons.length);
    for (final n in names) {
      expect(n.length, lessThanOrEqualTo(AnalyticsEvents.maxLength));
      expect(n.startsWith('BT_UNINSTALL_RSN_'), isTrue);
    }
  });
}
