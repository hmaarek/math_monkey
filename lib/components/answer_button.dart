import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum AnswerState { idle, correct, wrong }

class AnswerButton extends StatefulWidget {
  final int value;
  final AnswerState state;
  final VoidCallback? onTap;

  const AnswerButton({
    super.key,
    required this.value,
    this.state = AnswerState.idle,
    this.onTap,
  });

  @override
  State<AnswerButton> createState() => _AnswerButtonState();
}

class _AnswerButtonState extends State<AnswerButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _shake;
  late Animation<double> _offset;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _offset = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 0.0), weight: 1),
    ]).animate(_shake);
  }

  @override
  void didUpdateWidget(AnswerButton old) {
    super.didUpdateWidget(old);
    if (widget.state == AnswerState.wrong && old.state != AnswerState.wrong) {
      _shake.forward(from: 0);
      HapticFeedback.mediumImpact();
    }
    if (widget.state == AnswerState.correct && old.state != AnswerState.correct) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Color get _bgColor {
    switch (widget.state) {
      case AnswerState.correct:
        return const Color(0xFF4CAF50);
      case AnswerState.wrong:
        return const Color(0xFFF44336);
      case AnswerState.idle:
        return Colors.white;
    }
  }

  Color get _textColor {
    return widget.state == AnswerState.idle
        ? const Color(0xFF1A1A2E)
        : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (context, child) => Transform.translate(
        offset: Offset(_offset.value, 0),
        child: child,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: _bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.state == AnswerState.idle ? widget.onTap : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  widget.value.toString(),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _textColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
