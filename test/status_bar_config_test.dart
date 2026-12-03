import 'package:battery_customize/app/model/status_bar_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('per-icon settings survive the JSON round trip (prefs + native payload)', () {
    const c = StatusBarConfig(
      iconSizes: {StatusIcon.wifi: 22, StatusIcon.dateTime: 18},
      iconColors: {StatusIcon.signal: Color(0xFFFF3D9A)},
      showDate: true,
      dateFormat: DateFormatStyle.weekday,
      dateStyle: DateTextStyle.bold,
      dataType: '4G',
      hiddenIcons: {StatusIcon.airplane},
    );
    final back = StatusBarConfig.fromJson(c.toJson());
    expect(back, c);
    expect(back.iconSizeOf(StatusIcon.wifi), 22);
    expect(back.iconSizeOf(StatusIcon.signal), StatusBarConfig.defaultIconSizeDp);
    expect(back.iconColorOf(StatusIcon.signal), const Color(0xFFFF3D9A));
    expect(back.iconColorOf(StatusIcon.wifi), back.iconColor);
    expect(back.dataType, '4G');
  });

  test('old saved configs without the new keys load with defaults', () {
    final back = StatusBarConfig.fromJson({'batteryId': 'battery_trending_01'});
    expect(back.iconSizes, isEmpty);
    expect(back.showDate, isFalse);
    expect(back.dateFormat, DateFormatStyle.full);
    expect(back.dataType, 'Auto');
  });

  test('date formats match the native overlay patterns', () {
    final d = DateTime(2026, 11, 18); // Wednesday
    expect(DateFormatStyle.full.format(d), 'Wed, Nov 18');
    expect(DateFormatStyle.dayDate.format(d), 'Wed, 18');
    expect(DateFormatStyle.monthDate.format(d), 'Nov 18');
    expect(DateFormatStyle.weekday.format(d), 'Wednesday');
  });
}
