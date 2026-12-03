import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../Widgets/app_image.dart';
import '../../../../data/mock_catalog.dart';
import '../../../../model/status_bar_config.dart';
import '../../../../theme/app_colors.dart';

/// Draws stickers at their real screen position (x = fraction of width, y = dp from the screen top),
/// exactly where the native overlay will draw them. Must be laid out over the full screen.
class StickerLayer extends StatelessWidget {
  const StickerLayer({super.key, required this.stickers, this.selected});

  final List<StickerPlacement> stickers;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < stickers.length; i++)
            if (MockCatalog.byId(stickers[i].id) case final item?)
              Positioned(
                left: box.maxWidth * stickers[i].x - stickers[i].sizeDp / 2,
                top: stickers[i].y - stickers[i].sizeDp / 2,
                width: stickers[i].sizeDp,
                height: stickers[i].sizeDp,
                child: Transform.rotate(
                  angle: stickers[i].rotation * math.pi / 180,
                  child: CustomPaint(
                    foregroundPainter: i == selected ? _DashedFramePainter() : null,
                    child: Padding(padding: const EdgeInsets.all(6), child: ItemThumb(item)),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Pink→purple dashed rounded frame around the selected sticker (reference look).
class _DashedFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14));
    final paint = Paint()
      ..shader = AppGradients.brand.createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final metric in (Path()..addRRect(rect)).computeMetrics()) {
      for (double d = 0; d < metric.length; d += 16) {
        canvas.drawPath(metric.extractPath(d, d + 9), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
