import 'dart:math';
import 'package:flutter/material.dart';

/// Self-contained dancing monkey widget.
/// To remove: replace <DancingMonkey()> with <Text('🐒', style: TextStyle(fontSize: 80))>
class DancingMonkey extends StatefulWidget {
  final double size;
  const DancingMonkey({super.key, this.size = 200});

  @override
  State<DancingMonkey> createState() => _DancingMonkeyState();
}

class _DancingMonkeyState extends State<DancingMonkey>
    with TickerProviderStateMixin {
  late AnimationController _bobCtrl;
  late AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _bobCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..repeat(reverse: true);

    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bobCtrl.dispose();
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_bobCtrl, _waveCtrl]),
      builder: (_, __) => CustomPaint(
        size: Size(widget.size, widget.size),
        painter: _MonkeyPainter(
          bobValue: _bobCtrl.value,
          waveValue: _waveCtrl.value,
        ),
      ),
    );
  }
}

class _MonkeyPainter extends CustomPainter {
  final double bobValue;  // 0→1 (repeat reverse)
  final double waveValue; // 0→1 (repeat reverse)

  _MonkeyPainter({required this.bobValue, required this.waveValue});

  // ── Palette (matches reference) ──────────────────────────────────────────
  static const _brown     = Color(0xFF8B5E3C);
  static const _darkBrown = Color(0xFF5C3317);
  static const _midBrown  = Color(0xFFB87240);
  static const _tan       = Color(0xFFD4956A);
  static const _muzzle    = Color(0xFFEEC49A);
  static const _white     = Colors.white;
  static const _dark      = Color(0xFF1A0E08);
  static const _yellow    = Color(0xFFFFE135);
  static const _yellowDk  = Color(0xFFCCAA00);
  static const _green     = Color(0xFF5CB85C);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 200);

    // Body bobs ±6px
    final bob = (bobValue - 0.5) * 12;

    const cx   = 100.0;
    final headY = 58.0 + bob;
    final bodyY = 122.0 + bob;

    // Banana arm: left arm held high, slight bob
    final bananaAngle = -pi * 0.75 + bobValue * 0.18;

    // Waving arm: right arm swings out to side
    final waveAngle = pi * 0.35 - waveValue * 0.45;

    // Legs sway gently opposite to each other
    final leftLegSwing  = -waveValue * 0.18;
    final rightLegSwing =  waveValue * 0.18;

    // Tail sways with bob
    final tailSway = (bobValue - 0.5) * 18;

    // ── Draw order: tail → legs → body → arms → head ─────────────────────

    _drawTail(canvas, cx - 22, bodyY + 18, tailSway);
    _drawLeg(canvas, cx - 13, bodyY + 26, leftLegSwing,  false);
    _drawLeg(canvas, cx + 13, bodyY + 26, rightLegSwing, true);
    _drawBody(canvas, cx, bodyY);
    _drawBananaArm(canvas, cx - 24, bodyY - 16, bananaAngle);
    _drawWavingArm(canvas, cx + 24, bodyY - 16, waveAngle);
    _drawHead(canvas, cx, headY, (bobValue - 0.5) * 0.12);
  }

  // ── Tail ─────────────────────────────────────────────────────────────────
  void _drawTail(Canvas canvas, double x, double y, double sway) {
    final paint = Paint()
      ..color = _brown
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(x, y)
      ..cubicTo(
        x - 28 + sway,       y + 22,
        x - 42 + sway * 0.5, y - 8,
        x - 22 + sway * 1.2, y - 38,
      );
    canvas.drawPath(path, paint);
  }

  // ── Body ─────────────────────────────────────────────────────────────────
  void _drawBody(Canvas canvas, double cx, double cy) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: 52, height: 56),
        const Radius.circular(20),
      ),
      Paint()..color = _brown,
    );
    // Belly patch
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 4), width: 32, height: 38),
      Paint()..color = _tan,
    );
  }

  // ── Leg ──────────────────────────────────────────────────────────────────
  void _drawLeg(Canvas canvas, double x, double y, double angle, bool right) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);

    // Thigh
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 14), width: 17, height: 30),
        const Radius.circular(9),
      ),
      Paint()..color = _brown,
    );
    // Foot
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 30), width: 24, height: 14),
      Paint()..color = _midBrown,
    );
    // 3 toe bumps
    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(-4.0 + i * 5, 27),
        3.5,
        Paint()..color = _brown,
      );
    }
    canvas.restore();
  }

  // ── Banana arm (left, raised high) ───────────────────────────────────────
  void _drawBananaArm(Canvas canvas, double x, double y, double angle) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);

    // Upper arm
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 15), width: 14, height: 32),
        const Radius.circular(7),
      ),
      Paint()..color = _brown,
    );
    // Fist
    canvas.drawCircle(const Offset(0, 31), 9, Paint()..color = _midBrown);
    // Banana
    _drawBanana(canvas, 0, 18);

    canvas.restore();
  }

  void _drawBanana(Canvas canvas, double x, double y) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(-0.4);

    // Banana body
    final bananaPath = Path()
      ..moveTo(-5, 2)
      ..quadraticBezierTo(4, -16, 10, -28)
      ..quadraticBezierTo(16, -16, 13, 2)
      ..quadraticBezierTo(4, 6, -5, 2);

    canvas.drawPath(bananaPath, Paint()..color = _yellow);
    canvas.drawPath(
      bananaPath,
      Paint()
        ..color = _yellowDk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Green tip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(7, -34, 5, 8),
        const Radius.circular(3),
      ),
      Paint()..color = _green,
    );
    canvas.restore();
  }

  // ── Waving arm (right, out to side, open hand) ────────────────────────────
  void _drawWavingArm(Canvas canvas, double x, double y, double angle) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);

    // Upper arm
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 15), width: 14, height: 32),
        const Radius.circular(7),
      ),
      Paint()..color = _brown,
    );
    // Palm
    canvas.drawCircle(const Offset(0, 31), 9, Paint()..color = _midBrown);
    // 4 finger bumps
    for (int i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(-7.5 + i * 5.0, 24),
        4,
        Paint()..color = _midBrown,
      );
    }
    // Thumb bump
    canvas.drawCircle(const Offset(-11, 29), 4, Paint()..color = _midBrown);

    canvas.restore();
  }

  // ── Head ─────────────────────────────────────────────────────────────────
  void _drawHead(Canvas canvas, double cx, double cy, double tilt) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(tilt);

    // Ears (behind head)
    _drawEar(canvas, -33, 4);
    _drawEar(canvas,  33, 4);

    // Skull
    canvas.drawCircle(Offset.zero, 34, Paint()..color = _brown);

    // Hair tufts (4 spiky clumps on top)
    _drawHair(canvas);

    // Muzzle patch
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 13), width: 38, height: 28),
      Paint()..color = _muzzle,
    );

    // Eyes (large, expressive like the reference)
    _drawEye(canvas, -11, -6);
    _drawEye(canvas,  11, -6);

    // Eyebrows (arched, slightly raised = happy/friendly)
    _drawEyebrow(canvas, -11, -17, -0.15);
    _drawEyebrow(canvas,  11, -17,  0.15);

    // Nose
    canvas.drawCircle(const Offset(0, 9), 5.5, Paint()..color = _darkBrown);
    // Nostril sheen
    canvas.drawCircle(
      const Offset(-2, 8), 1.5,
      Paint()..color = _brown.withValues(alpha: 0.5),
    );
    canvas.drawCircle(
      const Offset(2, 8), 1.5,
      Paint()..color = _brown.withValues(alpha: 0.5),
    );

    // Open happy mouth with teeth
    _drawMouth(canvas);

    canvas.restore();
  }

  void _drawHair(Canvas canvas) {
    final paint = Paint()..color = _darkBrown;
    // 4 rounded spikes fanning across the top of the head
    final spikes = <({Offset pos, double w, double h, double angle})>[
      (pos: const Offset(-14, -30), w: 10, h: 16, angle: -0.3),
      (pos: const Offset(-5,  -34), w: 10, h: 16, angle: -0.1),
      (pos: const Offset( 5,  -34), w: 10, h: 16, angle:  0.1),
      (pos: const Offset( 14, -30), w: 10, h: 16, angle:  0.3),
    ];
    for (final s in spikes) {
      canvas.save();
      canvas.translate(s.pos.dx, s.pos.dy);
      canvas.rotate(s.angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: s.w, height: s.h),
        paint,
      );
      canvas.restore();
    }
  }

  void _drawEar(Canvas canvas, double dx, double dy) {
    canvas.drawCircle(Offset(dx, dy), 14, Paint()..color = _brown);
    canvas.drawCircle(Offset(dx, dy),  8, Paint()..color = _tan);
  }

  void _drawEye(Canvas canvas, double dx, double dy) {
    // White sclera — large like the reference
    canvas.drawCircle(Offset(dx, dy), 9, Paint()..color = _white);
    // Dark outline
    canvas.drawCircle(Offset(dx, dy), 9,
      Paint()
        ..color = _dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    // Iris
    canvas.drawCircle(Offset(dx, dy), 5.5, Paint()..color = _dark);
    // Main shine
    canvas.drawCircle(Offset(dx + 3, dy - 3), 2.5, Paint()..color = _white);
    // Small secondary shine
    canvas.drawCircle(Offset(dx - 2, dy + 3), 1, Paint()..color = _white);
  }

  void _drawEyebrow(Canvas canvas, double dx, double dy, double angle) {
    canvas.save();
    canvas.translate(dx, dy);
    canvas.rotate(angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-7, -3, 14, 5),
        const Radius.circular(3),
      ),
      Paint()..color = _darkBrown,
    );
    canvas.restore();
  }

  void _drawMouth(Canvas canvas) {
    // Dark mouth opening (oval)
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 21), width: 24, height: 14),
      Paint()..color = _darkBrown,
    );
    // Upper teeth strip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-10, 16, 20, 7),
        const Radius.circular(3),
      ),
      Paint()..color = _white,
    );
    // Tooth dividers
    final divPaint = Paint()..color = _dark..strokeWidth = 1;
    canvas.drawLine(const Offset(-3, 16), const Offset(-3, 23), divPaint);
    canvas.drawLine(const Offset(3,  16), const Offset(3,  23), divPaint);
    // Smile creases at corners
    final creasePaint = Paint()
      ..color = _darkBrown
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-12, 18), const Offset(-14, 24), creasePaint);
    canvas.drawLine(const Offset( 12, 18), const Offset( 14, 24), creasePaint);
  }

  @override
  bool shouldRepaint(_MonkeyPainter old) =>
      old.bobValue != bobValue || old.waveValue != waveValue;
}
