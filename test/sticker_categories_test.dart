import 'dart:io';

import 'package:battery_customize/app/data/asset_index.dart';
import 'package:battery_customize/app/data/mock_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(AssetIndex.init);

  test('sticker categories keep Chibi first, replace Love with Common, and have nine unique picks each', () {
    final categories = MockCatalog.stickerCategories;
    expect(categories.first.id, 'chibi');
    expect(categories.map((category) => category.id), isNot(contains('love')));
    expect(categories[1].id, 'common');
    final ids = <String>[];
    for (final category in categories) {
      final items = MockCatalog.stickers(category.id);
      expect(items, hasLength(9), reason: category.id);
      ids.addAll(items.map((item) => item.id));
    }
    expect(ids.toSet(), hasLength(ids.length), reason: 'Moved Common picks must not also appear in source tabs');
  });

  test('Common has three original picks per source and none from Chibi', () {
    final common = MockCatalog.stickers('common');
    for (final source in ['festival', 'sports', 'gta6']) {
      final picks = common.where((item) => item.categoryId == source).toList();
      expect(picks, hasLength(3));
      for (final item in picks) {
        expect(item.id, startsWith('sticker_${source}_'));
        expect(File(item.assetPath).existsSync(), isTrue);
        expect(MockCatalog.byId(item.id)?.assetPath, item.assetPath);
      }
      expect(
        MockCatalog.stickers(source).map((item) => item.id).toSet().intersection(picks.map((item) => item.id).toSet()),
        isEmpty,
      );
    }
    expect(common.any((item) => item.categoryId == 'chibi'), isFalse);
    expect(MockCatalog.stickers('chibi').first.id, 'sticker_chibi_01');
    expect(MockCatalog.stickers('chibi').last.id, 'sticker_chibi_09');
  });

  test('hidden and retired sticker IDs still resolve for saved selections', () {
    expect(MockCatalog.byId('sticker_love_01')?.id, 'sticker_love_01');
    for (final category in ['chibi', 'pets', 'festival', 'sports', 'gta6']) {
      for (var number = 1; number <= 12; number++) {
        final id = 'sticker_${category}_${number.toString().padLeft(2, '0')}';
        expect(MockCatalog.byId(id)?.id, id);
      }
    }
  });
}
