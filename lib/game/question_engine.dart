import 'dart:math';
import 'difficulty.dart';

class Question {
  final String text;
  final int correctAnswer;

  const Question({required this.text, required this.correctAnswer});
}

class QuestionEngine {
  final Random _rng = Random();

  Question generate(DifficultyConfig config) {
    final op = config.operations[_rng.nextInt(config.operations.length)];
    return _buildQuestion(op, config.maxOperand);
  }

  Question _buildQuestion(Operation op, int max) {
    switch (op) {
      case Operation.addition:
        final a = _rng.nextInt(max) + 1;
        final b = _rng.nextInt(max) + 1;
        return Question(text: '$a + $b', correctAnswer: a + b);

      case Operation.subtraction:
        final a = _rng.nextInt(max) + 1;
        final b = _rng.nextInt(a) + 1;
        return Question(text: '$a − $b', correctAnswer: a - b);

      case Operation.multiplication:
        final a = _rng.nextInt(min(max, 12)) + 1;
        final b = _rng.nextInt(min(max, 12)) + 1;
        return Question(text: '$a × $b', correctAnswer: a * b);

      case Operation.division:
        final b = _rng.nextInt(min(max, 12)) + 1;
        final result = _rng.nextInt(min(max, 12)) + 1;
        final a = b * result;
        return Question(text: '$a ÷ $b', correctAnswer: result);
    }
  }
}
