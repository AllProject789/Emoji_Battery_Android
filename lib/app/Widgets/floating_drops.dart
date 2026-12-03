import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Very light ambient background: soft translucent bubbles / drops slowly drifting upward with a gentle sway.
/// One ticker + one painter (cheap), `IgnorePointer`, and it pauses automatically when its tab is hidden
/// (the shell wraps tabs in `TickerMode`). Put it BEHIND the content in a Stack.
class FloatingDrops extends StatefulWidget {
  const FloatingDrops({super.key, this.count = 18, this.seed = 7});

  final int count;
  final int seed;

  @override
  State<FloatingDrops> createState() => _FloatingDropsState();
}

class _FloatingDropsState extends State<FloatingDrops> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  late final List<_Drop> _drops = _build();

  List<_Drop> _build() {
    final r = math.Random(widget.seed);
    return List.generate(widget.count, (i) {
      return _Drop(
        x: r.nextDouble(),
        phase: r.nextDouble(),
        // Sizes in logical px: mostly small, a few big soft ones.
        size: i % 5 == 0 ? 34 + r.nextDouble() * 22 : 8 + r.nextDouble() * 20,
        // Whole trips per 60 s loop (2 → 30 s, 3 → 20 s per trip): an integer, so the loop wrap is seamless.
        speed: (2 + r.nextInt(2)) / 60,
        sway: 6 + r.nextDouble() * 14,
        swayFreq: 0.5 + r.nextDouble() * 0.9,
        tint: i % 3 == 0 ? const Color(0xFFFFFFFF) : (i % 3 == 1 ? const Color(0xFFFFC2E2) : const Color(0xFFD9C2FF)),
        alpha: 0.26 + r.nextDouble() * 0.2,
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            painter: _DropsPainter(_drops, _c.value * 60), // seconds since start (0..60, loops)
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _Drop {
  const _Drop({
    required this.x,
    required this.phase,
    required this.size,
    required this.speed,
    required this.sway,
    required this.swayFreq,
    required this.tint,
    required this.alpha,
  });

  final double x, phase, size, speed, sway, swayFreq, alpha;
  final Color tint;
}

class _DropsPainter extends CustomPainter {
  _DropsPainter(this.drops, this.t);

  final List<_Drop> drops;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final d in drops) {
      // 0 = bottom, 1 = top.
      final p = (d.phase + t * d.speed) % 1.0;
      final y = size.height + d.size - p * (size.height + d.size * 2);
      final x = size.width * d.x + math.sin((t * d.swayFreq) + d.phase * 6.283) * d.sway;
      // Fade in at the bottom and out at the top so nothing pops.
      final edge = math.min(math.min(p / 0.12, (1 - p) / 0.18), 1.0).clamp(0.0, 1.0);
      final a = d.alpha * edge;
      final r = d.size / 2;
      final center = Offset(x, y);

      // Body: soft radial glass.
      final body = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [
            d.tint.withValues(alpha: a * 0.9),
            d.tint.withValues(alpha: a * 0.25),
            d.tint.withValues(alpha: 0),
          ],
          stops: const [0, 0.65, 1],
        ).createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawCircle(center, r, body);
      // Thin rim.
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: a * 0.9),
      );
      // Tiny highlight.
      canvas.drawCircle(
        center.translate(-r * 0.35, -r * 0.4),
        math.max(1.2, r * 0.16),
        Paint()..color = Colors.white.withValues(alpha: a * 1.8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DropsPainter old) => old.t != t;
}
