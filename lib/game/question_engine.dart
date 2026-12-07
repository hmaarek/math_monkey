import 'dart:math';
import 'difficulty.dart';

class Question {
  final String text;
  final int correctAnswer;
  final Operation operation;
  final DateTime _createdAt;

  Question({
    required this.text,
    required this.correctAnswer,
    required this.operation,
  }) : _createdAt = DateTime.now();

  /// Seconds elapsed since this question was displayed.
  double get elapsedSeconds =>
      DateTime.now().difference(_createdAt).inMilliseconds / 1000.0;
}

class QuestionEngine {
  final Random _rng = Random();

  /// Generate a question using the player's enabled operators and the
  /// level's number range. Operators are NOT filtered by level — the player
  /// selects them once before the game and they apply to all levels.
  Question generateForLevel(
    LevelConfig config,
    List<Operation> enabledOps,
  ) {
    final ops = enabledOps.isNotEmpty ? enabledOps : Operation.values.toList();
    final op  = ops[_rng.nextInt(ops.length)];
    return _build(op, config.minOperand, config.maxOperand);
  }

  Question _build(Operation op, int min, int max) {
    switch (op) {
      case Operation.addition:
        return _buildAddition(min, max);
      case Operation.subtraction:
        return _buildSubtraction(min, max);
      case Operation.multiplication:
        return _buildMultiplication(max);
      case Operation.division:
        return _buildDivision(max);
    }
  }

  Question _buildAddition(int min, int max) {
    final a = _rng.nextInt(max - min + 1) + min;
    final b = _rng.nextInt(max - min + 1) + min;
    return Question(
      text: '$a + $b',
      correctAnswer: a + b,
      operation: Operation.addition,
    );
  }

  Question _buildSubtraction(int min, int max) {
    // Ensure both operands >= 1 and result >= 1 (no negatives, no zeros).
    final lo = min < 1 ? 1 : min;
    if (max < 2 || lo >= max) return _buildAddition(min, max);
    final a = _rng.nextInt(max - lo) + lo + 1; // a in [lo+1, max]
    final b = _rng.nextInt(a - lo) + lo;        // b in [lo, a-1]
    return Question(
      text: '$a − $b',
      correctAnswer: a - b,
      operation: Operation.subtraction,
    );
  }

  Question _buildMultiplication(int max) {
    // First operand single-digit; second capped at 12.
    final a = _rng.nextInt(min(9, max)) + 1;
    final b = _rng.nextInt(min(12, max)) + 1;
    return Question(
      text: '$a × $b',
      correctAnswer: a * b,
      operation: Operation.multiplication,
    );
  }

  Question _buildDivision(int max) {
    final cap      = min(12, max);
    final divisor  = _rng.nextInt(cap) + 1;
    final quotient = _rng.nextInt(cap) + 1;
    return Question(
      text: '${divisor * quotient} ÷ $divisor',
      correctAnswer: quotient,
      operation: Operation.division,
    );
  }
}
