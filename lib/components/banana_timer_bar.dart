import 'package:flutter/material.dart';

/// 10-banana timer bar — bananas disappear one by one as time runs out.
/// Drop-in replacement for TimerBar / VineTimerBar — same constructor.
/// To revert: swap BananaTimerBar → TimerBar (or VineTimerBar) in game_screen.dart.
class BananaTimerBar extends StatefulWidget {
  final double fraction;    // 1.0 = full time, 0.0 = time up
  final double secondsLeft;
  final bool   bonusPulse;  // true when a time bonus just landed

  const BananaTimerBar({
    super.key,
    required this.fraction,
    required this.secondsLeft,
    this.bonusPulse = false,
  });

  @override
  State<BananaTimerBar> createState() => _BananaTimerBarState();
}

class _BananaTimerBarState extends State<BananaTimerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    // Start at 1.0 so (1 - value) = 0 → no glow until a bonus fires
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(BananaTimerBar old) {
    super.didUpdateWidget(old);
    if (!old.bonusPulse && widget.bonusPulse) {
      _pulseCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const totalBananas = 10;
    final alive =
        (widget.fraction * totalBananas).ceil().clamp(0, totalBananas);

    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, child) {
        final glowOpacity = (1.0 - _pulseCtrl.value).clamp(0.0, 1.0);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: glowOpacity > 0.02
                ? [
                    BoxShadow(
                      color: const Color(0xFF00C853)
                          .withValues(alpha: glowOpacity * 0.85),
                      blurRadius: 28,
                      spreadRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF5C3317),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFF3B1F0A), width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: const Color(0xFF8B5E3C).withValues(alpha: 0.6),
              blurRadius: 4,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(totalBananas, (i) {
            final isAlive = i < alive;
            final isLast  = i == alive - 1 && alive <= 3;
            Color? tint;
            if (isAlive && alive <= 2) {
              tint = const Color(0xFFE53935);
            } else if (isAlive && alive <= 3) {
              tint = const Color(0xFFFF8C00);
            }
            return _BananaIcon(alive: isAlive, urgent: isLast, tint: tint);
          }),
        ),
      ),
    );
  }
}

class _BananaIcon extends StatefulWidget {
  final bool alive;
  final bool urgent;
  final Color? tint;

  const _BananaIcon({required this.alive, required this.urgent, this.tint});

  @override
  State<_BananaIcon> createState() => _BananaIconState();
}

class _BananaIconState extends State<_BananaIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _wobble;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _wobble = Tween(begin: -0.15, end: 0.15).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(_BananaIcon old) {
    super.didUpdateWidget(old);
    if (widget.urgent && widget.alive) {
      if (!_ctrl.isAnimating) _ctrl.repeat(reverse: true);
    } else {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _wobble,
      builder: (_, child) => Transform.rotate(
        angle: widget.urgent && widget.alive ? _wobble.value : 0,
        child: child,
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: widget.alive ? 1.0 : 0.15,
        child: widget.tint != null
            ? ColorFiltered(
                colorFilter: ColorFilter.mode(
                  widget.tint!,
                  BlendMode.srcATop,
                ),
                child: Text(
                  '🍌',
                  style: TextStyle(fontSize: widget.alive ? 36 : 30),
                ),
              )
            : Text(
                '🍌',
                style: TextStyle(fontSize: widget.alive ? 36 : 30),
              ),
      ),
    );
  }
}
