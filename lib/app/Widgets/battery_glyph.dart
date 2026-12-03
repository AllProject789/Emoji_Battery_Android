import 'package:flutter/material.dart';

/// A cute drawn battery: rounded body, cap, coloured fill and an optional emoji
/// peeking over it. Used as fallback art and inside the status bar preview.
class BatteryGlyph extends StatelessWidget {
  const BatteryGlyph({
    super.key,
    required this.color,
    this.level = 0.7,
    this.emoji,
    this.width = 64,
    this.showPercent = false,
    this.charging = false,
  });

  final Color color;

  /// 0..1
  final double level;
  final String? emoji;
  final double width;
  final bool showPercent;
  final bool charging;

  @override
  Widget build(BuildContext context) {
    final h = width * 0.5;
    return SizedBox(
      width: width,
      height: h + (emoji != null ? width * 0.22 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: h,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: level.clamp(0, 1)),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => CustomPaint(
                painter: _BatteryPainter(color: color, level: v),
              ),
            ),
          ),
          if (showPercent || charging)
            Positioned(
              bottom: 0,
              left: 0,
              right: width * 0.08,
              height: h,
              child: Center(
                child: charging
                    ? Icon(Icons.bolt_rounded, size: h * 0.7, color: Colors.white)
                    : Text(
                        '${(level * 100).round()}%',
                        style: TextStyle(
                          fontSize: h * 0.42,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          shadows: const [Shadow(blurRadius: 2, color: Colors.black26)],
                        ),
                      ),
              ),
            ),
          if (emoji != null)
            Positioned(
              top: 0,
              left: width * 0.18,
              child: Text(emoji!, style: TextStyle(fontSize: width * 0.36, height: 1)),
            ),
        ],
      ),
    );
  }
}

/// Drawn stand-in for a battery PNG in the STATUS BAR (preview + overlay use the same geometry).
///
/// Battery PNGs are 2:1 with the character on top and the battery body in the lower part
/// (body centre ≈ 70% down, body height ≈ 40%). This draws the same layout in its box:
/// small body centred at 70% height, emoji sitting on top of it — so the bar can centre
/// the BODY on its middle line and let the character rise above, like the reference app.
/// Keep in sync with `StatusBarOverlayView.drawBattery()`.
class StatusBarBatteryArt extends StatelessWidget {
  const StatusBarBatteryArt({super.key, required this.color, this.level = 0.7, this.emoji});

  final Color color;
  final double level;
  final String? emoji;

  /// Body box inside the art box (fractions of width / height). Mirrors native.
  static const bodyLeft = 0.21, bodyWidth = 0.56, bodyTop = 0.5, bodyHeight = 0.4;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) {
        final w = box.maxWidth, h = box.maxHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: w * bodyLeft,
              top: h * bodyTop,
              width: w * bodyWidth,
              height: h * bodyHeight,
              child: CustomPaint(
                painter: _BatteryPainter(color: color, level: level.clamp(0, 1)),
              ),
            ),
            if (emoji != null)
              Positioned(
                left: w * bodyLeft,
                width: w * bodyWidth * 0.93, // centre over the body, not the cap
                top: h * 0.1,
                child: Center(
                  child: Text(emoji!, style: TextStyle(fontSize: h * 0.46, height: 1)),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BatteryPainter extends CustomPainter {
  _BatteryPainter({required this.color, required this.level});
  final Color color;
  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    final capW = size.width * 0.07;
    final bodyW = size.width - capW;
    final stroke = size.height * 0.08;
    final r = Radius.circular(size.height * 0.28);

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(stroke / 2, stroke / 2, bodyW - stroke, size.height - stroke),
      r,
    );
    // Shell
    canvas.drawRRect(body, Paint()..color = Colors.white);
    // Fill
    final inset = stroke * 1.4;
    final fillMaxW = body.width - inset * 2;
    final fill = RRect.fromRectAndRadius(
      Rect.fromLTWH(body.left + inset, body.top + inset, fillMaxW * level, body.height - inset * 2),
      Radius.circular(size.height * 0.18),
    );
    canvas.drawRRect(
      fill,
      Paint()
        ..shader = LinearGradient(
          colors: [color, Color.lerp(color, Colors.white, 0.35)!],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(fill.outerRect),
    );
    // Outline
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Color.lerp(color, Colors.black, 0.25)!,
    );
    // Cap
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(bodyW - stroke / 2, size.height * 0.32, capW, size.height * 0.36),
      Radius.circular(capW),
    );
    canvas.drawRRect(cap, Paint()..color = Color.lerp(color, Colors.black, 0.25)!);
  }

  @override
  bool shouldRepaint(_BatteryPainter old) => old.color != color || old.level != level;
}
