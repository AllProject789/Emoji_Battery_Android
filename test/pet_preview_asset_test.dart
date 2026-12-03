import 'dart:ui' as ui;

import 'package:battery_customize/app/data/asset_index.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled pet UI previews use single-frame images', () async {
    await AssetIndex.init();
    var checked = 0;
    for (final category in AssetIndex.subdirs('assets/images/pets/')) {
      for (final asset in AssetIndex.imagesIn('assets/images/pets/$category/')) {
        final preview = AssetIndex.petPreviewPath(asset);
        expect(preview, startsWith('assets/images/pet_frames/$category/'));
        expect(preview, endsWith('_1.webp'));
        final bytes = await rootBundle.load(preview);
        final codec = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
        try {
          expect(codec.frameCount, 1, reason: preview);
        } finally {
          codec.dispose();
        }
        checked++;
      }
    }
    expect(checked, greaterThan(0));
    expect(AssetIndex.petPreviewPath('assets/images/animations/a_01.webp'), 'assets/images/animations/a_01.webp');
  });
}
