import 'package:flutter/material.dart';

class QuestionCard extends StatefulWidget {
  final String questionText;
  final int questionNumber;
  final int totalQuestions;
  final String input;
  final bool? answerCorrect; // null = unanswered, true/false = feedback

  const QuestionCard({
    super.key,
    required this.questionText,
    required this.questionNumber,
    required this.totalQuestions,
    this.input = '',
    this.answerCorrect,
  });

  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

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
    if (old.questionText != widget.questionText) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _answerColor {
    if (widget.answerCorrect == true) return const Color(0xFF4CAF50);
    if (widget.answerCorrect == false) return const Color(0xFFF44336);
    return Colors.deepPurple;
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              'Question ${widget.questionNumber} / ${widget.totalQuestions}',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[500],
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            // Question + inline answer on one row
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  widget.questionText,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                Text(
                  '=',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    color: Colors.deepPurple[300],
                  ),
                ),
                // Answer area
                _InlineAnswer(
                  input: widget.input,
                  answerColor: _answerColor,
                  answerCorrect: widget.answerCorrect,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineAnswer extends StatefulWidget {
  final String input;
  final Color answerColor;
  final bool? answerCorrect;

  const _InlineAnswer({
    required this.input,
    required this.answerColor,
    this.answerCorrect,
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
    final hasInput = widget.input.isNotEmpty;
    final isAnswered = widget.answerCorrect != null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 150),
          style: TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w900,
            color: hasInput ? widget.answerColor : Colors.grey[300]!,
          ),
          child: Text(hasInput ? widget.input : '?'),
        ),
        // Blinking cursor — only while unanswered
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
        // Feedback icon after answer
        if (isAnswered) ...[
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
