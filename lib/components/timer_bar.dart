import 'package:flutter/material.dart';

class TimerBar extends StatelessWidget {
  final double fraction; // 1.0 = full, 0.0 = empty
  final double secondsLeft;

  const TimerBar({
    super.key,
    required this.fraction,
    required this.secondsLeft,
  });

  Color get _barColor {
    if (fraction > 0.5) return const Color(0xFF4CAF50);
    if (fraction > 0.25) return const Color(0xFFFFC107);
    return const Color(0xFFF44336);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.timer, size: 18, color: Colors.white70),
              Text(
                secondsLeft > 0 ? secondsLeft.ceil().toString() : '0',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 12,
            backgroundColor: Colors.white24,
            valueColor: AlwaysStoppedAnimation<Color>(_barColor),
          ),
        ),
      ],
    );
  }
}
