import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../audio/audio_manager.dart';

// Each digit gets its own fun color
const _digitColors = [
  Color(0xFFFF6B6B), // 0 — coral red
  Color(0xFFFF9F43), // 1 — orange
  Color(0xFFFFD93D), // 2 — yellow
  Color(0xFF6BCB77), // 3 — green
  Color(0xFF4ECDC4), // 4 — teal
  Color(0xFF45B7D1), // 5 — sky blue
  Color(0xFF9B59B6), // 6 — purple
  Color(0xFFE91E8C), // 7 — pink
  Color(0xFF00B894), // 8 — emerald
  Color(0xFFE17055), // 9 — salmon
];

class CalculatorKeyboard extends StatelessWidget {
  final String input;           // current typed value, e.g. "42"
  final ValueChanged<String> onInput;   // digit tapped
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;
  final bool submitEnabled;

  const CalculatorKeyboard({
    super.key,
    required this.input,
    required this.onInput,
    required this.onBackspace,
    required this.onSubmit,
    this.submitEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Key rows — each takes equal share of remaining space
        Expanded(child: _row(['7', '8', '9'])),
        const SizedBox(height: 8),
        Expanded(child: _row(['4', '5', '6'])),
        const SizedBox(height: 8),
        Expanded(child: _row(['1', '2', '3'])),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _KeyButton(
                  label: '⌫',
                  color: const Color(0xFFFF6B6B),
                  textColor: Colors.white,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    AudioManager.keyClick();
                    onBackspace();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KeyButton(
                  label: '0',
                  color: _digitColors[0],
                  textColor: Colors.white,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onInput('0');
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KeyButton(
                  label: '✓',
                  color: submitEnabled
                      ? const Color(0xFF6BCB77)
                      : Colors.white24,
                  textColor: Colors.white,
                  fontSize: 26,
                  onTap: submitEnabled
                      ? () {
                          HapticFeedback.mediumImpact();
                          onSubmit();
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(List<String> digits) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: digits.map((d) {
        final idx = int.parse(d);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: digits.first == d ? 0 : 4,
              right: digits.last == d ? 0 : 4,
            ),
            child: _KeyButton(
              label: d,
              color: _digitColors[idx],
              textColor: Colors.white,
              onTap: () {
                HapticFeedback.selectionClick();
                AudioManager.keyClick();
                onInput(d);
              },
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _KeyButton extends StatefulWidget {
  final String label;
  final Color color;
  final Color textColor;
  final double fontSize;
  final VoidCallback? onTap;

  const _KeyButton({
    required this.label,
    required this.color,
    required this.textColor,
    this.fontSize = 28,
    this.onTap,
  });

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 150),
    );
    _scale = Tween(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTapDown: widget.onTap != null ? (_) => _ctrl.forward() : null,
        onTapUp: widget.onTap != null
            ? (_) {
                _ctrl.reverse();
                widget.onTap!();
              }
            : null,
        onTapCancel: () => _ctrl.reverse(),
        child: Container(
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.5),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
              // Bottom "3D" edge
              BoxShadow(
                color: widget.color.withValues(alpha: 0.8),
                blurRadius: 0,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Center(
            child: Text(
              widget.label,
              style: TextStyle(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w900,
                color: widget.textColor,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    offset: const Offset(1, 2),
                    blurRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

