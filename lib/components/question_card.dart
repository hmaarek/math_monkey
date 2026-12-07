import 'package:flutter/material.dart';

class QuestionCard extends StatefulWidget {
  final String questionText;
  final String input;
  final bool? answerCorrect; // null = unanswered, true/false = feedback
  /// Optional subtitle shown above the question (e.g. "Level 2 · 🔥 3").
  final String? progressLabel;
  /// When true the card turns green — used to reveal the correct answer
  /// during the wrong-answer lockout period.
  final bool isReveal;

  const QuestionCard({
    super.key,
    required this.questionText,
    this.input        = '',
    this.answerCorrect,
    this.progressLabel,
    this.isReveal     = false,
  });

  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _controller.forward();
  }

  @override
  void didUpdateWidget(QuestionCard old) {
    super.didUpdateWidget(old);
    if (old.questionText != widget.questionText) _controller.forward(from: 0);
    // Pop the card when it switches to reveal mode
    if (!old.isReveal && widget.isReveal)        _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _answerColor {
    if (widget.isReveal)                   return Colors.white;
    if (widget.answerCorrect == true)      return const Color(0xFF4CAF50);
    if (widget.answerCorrect == false)     return const Color(0xFFF44336);
    return Colors.deepPurple;
  }

  @override
  Widget build(BuildContext context) {
    final bgColor       = widget.isReveal ? const Color(0xFF2E7D32) : Colors.white;
    final questionColor = widget.isReveal ? Colors.white           : const Color(0xFF1A1A2E);
    final equalsColor   = widget.isReveal ? Colors.white70         : Colors.deepPurple[300]!;
    final labelColor    = widget.isReveal ? Colors.white70         : Colors.grey[500]!;

    return ScaleTransition(
      scale: _scale,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: widget.isReveal
                  ? const Color(0xFF2E7D32).withValues(alpha: 0.5)
                  : Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top label — "✓ Correct answer" in reveal mode, progress otherwise
            if (widget.isReveal) ...[
              const Text(
                '✓  Correct answer',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
            ] else if (widget.progressLabel != null) ...[
              Text(
                widget.progressLabel!,
                style: TextStyle(
                  fontSize: 13,
                  color: labelColor,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
            ],

            // Question + answer row
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  widget.questionText,
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    color: questionColor,
                  ),
                ),
                Text(
                  '=',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    color: equalsColor,
                  ),
                ),
                _InlineAnswer(
                  input:         widget.input,
                  answerColor:   _answerColor,
                  answerCorrect: widget.answerCorrect,
                  isReveal:      widget.isReveal,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _InlineAnswer extends StatefulWidget {
  final String input;
  final Color  answerColor;
  final bool?  answerCorrect;
  final bool   isReveal;

  const _InlineAnswer({
    required this.input,
    required this.answerColor,
    this.answerCorrect,
    this.isReveal = false,
  });

  @override
  State<_InlineAnswer> createState() => _InlineAnswerState();
}

class _InlineAnswerState extends State<_InlineAnswer>
    with SingleTickerProviderStateMixin {
  late AnimationController _cursorCtrl;

  @override
  void initState() {
    super.initState();
    _cursorCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _cursorCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasInput  = widget.input.isNotEmpty;
    final isAnswered = widget.answerCorrect != null || widget.isReveal;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 150),
          style: TextStyle(
            fontSize: widget.isReveal ? 44 : 38,
            fontWeight: FontWeight.w900,
            color: hasInput ? widget.answerColor : Colors.grey[300]!,
          ),
          child: Text(hasInput ? widget.input : '?'),
        ),
        // Blinking cursor — hidden when answered or in reveal mode
        if (!isAnswered)
          FadeTransition(
            opacity: _cursorCtrl,
            child: Container(
              width: 3,
              height: 34,
              margin: const EdgeInsets.only(left: 2),
              decoration: BoxDecoration(
                color: Colors.deepPurple[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        // Feedback icon — hidden in reveal mode (the green card speaks for itself)
        if (isAnswered && !widget.isReveal) ...[
          const SizedBox(width: 6),
          Text(
            widget.answerCorrect == true ? '✓' : '✗',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: widget.answerColor,
            ),
          ),
        ],
      ],
    );
  }
}
