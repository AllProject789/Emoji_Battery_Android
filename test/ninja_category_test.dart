import 'dart:io';

import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Ninja is the 4th battery category on Home, after GTA 6', () {
    final ids = MockCatalog.categories.map((c) => c.id).toList();
    expect(ids.take(4), ['trending', 'christmas', 'gta6', 'ninja']);
    expect(MockCatalog.categories[3].title, 'Ninja');
  });

  test('Ninja has 12 batteries and 12 emoji items, and every art file exists', () {
    expect(MockCatalog.batteries('ninja'), hasLength(12));
    expect(MockCatalog.emojis('ninja'), hasLength(12));
    for (final item in [...MockCatalog.batteries('ninja'), ...MockCatalog.emojis('ninja')]) {
      expect(File(item.assetPath).existsSync(), isTrue, reason: item.assetPath);
    }
  });

  test('Ninja asset folders are registered in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final folder in ['batteries', 'emojis']) {
      expect(pubspec, contains('assets/images/$folder/ninja/'));
    }
  });
}
