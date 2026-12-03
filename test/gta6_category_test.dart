import 'dart:io';

import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GTA 6 is the 3rd battery category on Home, after Trending and Christmas', () {
    final ids = MockCatalog.categories.map((c) => c.id).toList();
    expect(ids.take(3), ['trending', 'christmas', 'gta6']);
    expect(MockCatalog.categories[2].title, 'GTA 6');
  });

  test('GTA 6 has 12 batteries, 12 emoji items and 12 stickers, and every art file exists', () {
    expect(MockCatalog.batteries('gta6'), hasLength(12));
    expect(MockCatalog.emojis('gta6'), hasLength(12));
    for (final item in [...MockCatalog.batteries('gta6'), ...MockCatalog.emojis('gta6')]) {
      expect(File(item.assetPath).existsSync(), isTrue, reason: item.assetPath);
    }
    for (var i = 1; i <= 12; i++) {
      final n = i.toString().padLeft(2, '0');
      expect(File('assets/images/stickers/gta6/s_$n.webp').existsSync(), isTrue, reason: 's_$n.webp');
    }
  });

  test('GTA 6 asset folders are registered in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final folder in ['batteries', 'emojis', 'stickers']) {
      expect(pubspec, contains('assets/images/$folder/gta6/'));
    }
  });
}
