import 'package:flutter/material.dart';

import '../../../../Widgets/app_image.dart';
import '../../../../data/mock_catalog.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_icons.dart';

/// Art for the Sticker entry cards (Home first row, Customize). Uses the generated card PNG when present,
/// otherwise a drawn version of the reference: yellow phone-frame sticker + floating heart.
class StickerCardArt extends StatelessWidget {
  const StickerCardArt({super.key});

  @override
  Widget build(BuildContext context) {
    return AppImage(AppIcons.cardStickers, fallback: const _Fallback());
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback();

  @override
  Widget build(BuildContext context) {
    final sticker = MockCatalog.stickers('chibi').first;
    return FittedBox(
      child: SizedBox(
        width: 120,
        height: 90,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              top: 6,
              child: Container(
                width: 70,
                height: 78,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFA000), width: 3),
                ),
                child: ItemThumb(sticker),
              ),
            ),
            Positioned(right: 0, bottom: 0, width: 54, height: 54, child: ItemThumb(MockCatalog.stickers('pets')[1])),
            const Positioned(right: 8, top: 0, child: Text('💗', style: TextStyle(fontSize: 20))),
          ],
        ),
      ),
    );
  }
}
