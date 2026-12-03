import 'package:battery_customize/app/data/services/facebook_events_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const table = '{"date":"2026-11-21","vnd":{"usd":0.0000393,"inr":0.0032}}';

  test('AdMob USD revenue is converted to VND with the shared rate table', () {
    final (value, currency) = FacebookEventsService.convertCurrency(0.01, 'USD', tableJson: table);
    expect(currency, 'VND');
    expect(value, closeTo(0.01 / 0.0000393, 0.001));
  });

  test('missing table, missing rate or bad JSON keeps AdMob value and currency', () {
    expect(FacebookEventsService.convertCurrency(0.5, 'usd', tableJson: '{}'), (0.5, 'USD'));
    expect(FacebookEventsService.convertCurrency(0.5, 'EUR', tableJson: table), (0.5, 'EUR'));
    expect(FacebookEventsService.convertCurrency(0.5, 'USD', tableJson: 'not json'), (0.5, 'USD'));
  });
}
