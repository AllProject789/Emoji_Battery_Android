import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../Widgets/app_image.dart';
import '../../../data/mock_catalog.dart';
import '../../../theme/app_colors.dart';

/// Drawn art for the Home first-row cards (until dedicated card PNGs exist).

/// Dynamic Island card: black island pill with tiny characters, a pendant hanging under it.
class IslandCardArt extends StatelessWidget {
  const IslandCardArt({super.key});

  @override
  Widget build(BuildContext context) {
    final pet = MockCatalog.animations[2];
    return FittedBox(
      child: SizedBox(
        width: 120,
        height: 90,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 6,
              child: Container(
                width: 96,
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(13)),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('🎀', style: TextStyle(fontSize: 12)),
                    Text('💗', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 34,
              width: 50,
              height: 50,
              child: ItemThumb(pet)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .rotate(begin: -0.03, end: 0.03, duration: 1200.ms, curve: Curves.easeInOut),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pet On Screen card: mini phone with app dots and a pet walking on its bottom edge.
class PetCardArt extends StatelessWidget {
  const PetCardArt({super.key});

  @override
  Widget build(BuildContext context) {
    final pet = MockCatalog.animations.first;
    return FittedBox(
      child: SizedBox(
        width: 120,
        height: 90,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 4,
              right: 4,
              top: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2B2B3A), width: 3),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in AppColors.rainbow.take(8))
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 6,
              bottom: 2,
              width: 44,
              height: 44,
              child: ItemThumb(pet)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .moveY(begin: 0, end: -4, duration: 450.ms, curve: Curves.easeOut),
            ),
          ],
        ),
      ),
    );
  }
}
