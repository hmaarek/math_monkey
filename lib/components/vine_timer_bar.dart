import 'dart:math';
import 'package:flutter/material.dart';

/// Jungle-themed fuse/vine timer bar.
/// Drop-in replacement for TimerBar — same constructor signature.
/// To revert: in game_screen.dart change VineTimerBar → TimerBar
/// and swap the import.
class VineTimerBar extends StatefulWidget {
  final double fraction;    // 1.0 = full time, 0.0 = time up
  final double secondsLeft;

  const VineTimerBar({
    super.key,
    required this.fraction,
    required this.secondsLeft,
  });

  @override
  State<VineTimerBar> createState() => _VineTimerBarState();
}

class _VineTimerBarState extends State<VineTimerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _flicker;

  @override
  void initState() {
    super.initState();
    _flicker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _flicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secs = widget.secondsLeft > 0 ? widget.secondsLeft.ceil() : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Seconds label
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('⏳', style: TextStyle(fontSize: 14)),
              Text(
                '$secs',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Vine fuse
        AnimatedBuilder(
          animation: _flicker,
          builder: (_, __) => CustomPaint(
            size: const Size(double.infinity, 22),
            painter: _VinePainter(
              fraction: widget.fraction.clamp(0.0, 1.0),
              flickerValue: _flicker.value,
            ),
          ),
        ),
      ],
    );
  }
}

class _VinePainter extends CustomPainter {
  final double fraction;     // how much vine is left (1=full, 0=gone)
  final double flickerValue; // 0→1 animation for flame

  _VinePainter({required this.fraction, required this.flickerValue});

  // ── Colours ────────────────────────────────────────────────────────────────
  static const _vineGreen  = Color(0xFF4A7C3F);
  static const _vineMid    = Color(0xFF7B5E3A);  // brown rope mid
  static const _vineYellow = Color(0xFFD4A017);
  static const _vineRed    = Color(0xFFB83232);
  static const _ashDark    = Color(0xFF3A3A3A);
  static const _ashLight   = Color(0xFF7A7A7A);
  static const _flameOuter = Color(0xFFFF6B00);
  static const _flameMid   = Color(0xFFFFD700);
  static const _flameInner = Color(0xFFFFFFAA);

  // Vine colour shifts green→yellow→red as fraction drops
  Color get _vineColor {
    if (fraction > 0.5) return _vineGreen;
    if (fraction > 0.25) return _vineYellow;
    return _vineRed;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h / 2;

    // How far along the vine the flame sits
    final flameX = w * fraction;

    // ── Build the wavy vine path ────────────────────────────────────────────
    // We use a gentle sine-like wave via cubic beziers
    Path _wavePath(double fromX, double toX) {
      final path = Path()..moveTo(fromX, midY);
      const segments = 6;
      final segW = (toX - fromX) / segments;
      for (int i = 0; i < segments; i++) {
        final x0 = fromX + i * segW;
        final x1 = fromX + (i + 1) * segW;
        final up = (i % 2 == 0) ? -4.0 : 4.0;
        path.cubicTo(
          x0 + segW * 0.33, midY + up,
          x0 + segW * 0.66, midY + up,
          x1, midY,
        );
      }
      return path;
    }

    final strokeAlive = Paint()
      ..color = _vineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    final strokeCore = Paint()
      ..color = _vineMid.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final strokeAsh = Paint()
      ..color = _ashDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final strokeAshLight = Paint()
      ..color = _ashLight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    // ── Draw burnt (ash) section — left of flame ────────────────────────────
    if (fraction < 1.0) {
      canvas.drawPath(_wavePath(0, flameX), strokeAsh);
      canvas.drawPath(_wavePath(0, flameX), strokeAshLight);
    }

    // ── Draw alive vine section — right of flame ────────────────────────────
    if (fraction > 0.0) {
      canvas.drawPath(_wavePath(flameX, w), strokeAlive);
      // Bright core highlight
      canvas.drawPath(_wavePath(flameX, w), strokeCore);
    }

    // ── Leaf nubs along the alive section ──────────────────────────────────
    _drawLeafNubs(canvas, flameX, w, midY);

    // ── Flame tip at the burn point ────────────────────────────────────────
    if (fraction > 0.0 && fraction < 1.0) {
      _drawFlame(canvas, flameX, midY);
    }

    // ── End cap: small leaf knot at right end ─────────────────────────────
    _drawEndKnot(canvas, w, midY);
  }

  void _drawFlame(Canvas canvas, double x, double midY) {
    final flicker = flickerValue * 3;
    final baseH = 12.0 + flicker;
    final tipH  = 18.0 + flicker * 1.5;

    // Outer flame
    final outer = Path()
      ..moveTo(x, midY + 4)
      ..quadraticBezierTo(x - 6, midY - baseH * 0.5, x, midY - tipH)
      ..quadraticBezierTo(x + 6, midY - baseH * 0.5, x, midY + 4);
    canvas.drawPath(outer, Paint()..color = _flameOuter);

    // Mid flame
    final mid = Path()
      ..moveTo(x, midY + 2)
      ..quadraticBezierTo(x - 3, midY - baseH * 0.4, x, midY - tipH * 0.7)
      ..quadraticBezierTo(x + 3, midY - baseH * 0.4, x, midY + 2);
    canvas.drawPath(mid, Paint()..color = _flameMid);

    // Inner bright core
    canvas.drawCircle(Offset(x, midY - 5), 2.5, Paint()..color = _flameInner);
  }

  void _drawLeafNubs(Canvas canvas, double fromX, double toX, double midY) {
    final paint = Paint()..color = _vineGreen.withValues(alpha: 0.7);
    const spacing = 28.0;
    int count = ((toX - fromX) / spacing).floor();
    for (int i = 1; i <= count; i++) {
      final x = fromX + i * spacing;
      final up = (i % 2 == 0);
      final yTip = up ? midY - 9 : midY + 9;
      final path = Path()
        ..moveTo(x - 4, midY)
        ..quadraticBezierTo(x, yTip, x + 4, midY);
      canvas.drawPath(
        path,
        Paint()
          ..color = _vineGreen.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawEndKnot(Canvas canvas, double x, double midY) {
    canvas.drawCircle(
      Offset(x, midY),
      5,
      Paint()..color = _vineMid,
    );
    canvas.drawCircle(
      Offset(x, midY),
      5,
      Paint()
        ..color = _vineGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_VinePainter old) =>
      old.fraction != fraction || old.flickerValue != flickerValue;
}
