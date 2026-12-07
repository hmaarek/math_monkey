enum Operation { addition, subtraction, multiplication, division }

extension OperationExt on Operation {
  String get symbol {
    switch (this) {
      case Operation.addition:       return '+';
      case Operation.subtraction:    return '−';
      case Operation.multiplication: return '×';
      case Operation.division:       return '÷';
    }
  }

  /// Base points awarded for a correct answer with this operator.
  int get points {
    switch (this) {
      case Operation.multiplication:
      case Operation.division:
        return 10;
      case Operation.addition:
      case Operation.subtraction:
        return 5;
    }
  }
}

/// Configuration for one difficulty level.
/// Levels differ only in number range — the player's chosen operators
/// are used on every level (selected before the game starts).
class LevelConfig {
  final int level;
  final String name;
  final String bgAsset;
  final int minOperand;         // smallest number used in questions
  final int maxOperand;         // largest number used in questions
  final int questionsToAdvance; // correct answers needed to advance; 0 = final level

  const LevelConfig({
    required this.level,
    required this.name,
    required this.bgAsset,
    required this.minOperand,
    required this.maxOperand,
    required this.questionsToAdvance,
  });
}

/// The 6 game levels — number ranges match the original Android Math Monkey.
/// Operators are the same on every level (player picks them before starting).
class Levels {
  static const List<LevelConfig> all = [
    LevelConfig(
      level: 1, name: 'Jungle Clearing',
      bgAsset: 'assets/images/jungle_bg.png',
      minOperand: 0, maxOperand: 5,  questionsToAdvance: 10,
    ),
    LevelConfig(
      level: 2, name: 'Flower Garden',
      bgAsset: 'assets/images/bg_level_2.png',
      minOperand: 2, maxOperand: 8,  questionsToAdvance: 10,
    ),
    LevelConfig(
      level: 3, name: 'Riverside',
      bgAsset: 'assets/images/bg_level_3.png',
      minOperand: 5, maxOperand: 12, questionsToAdvance: 50,
    ),
    LevelConfig(
      level: 4, name: 'Volcano Island',
      bgAsset: 'assets/images/bg_level_4.png',
      minOperand: 6, maxOperand: 14, questionsToAdvance: 50,
    ),
    LevelConfig(
      level: 5, name: 'Night Jungle',
      bgAsset: 'assets/images/bg_level_5.png',
      minOperand: 7, maxOperand: 20, questionsToAdvance: 100,
    ),
    LevelConfig(
      level: 6, name: 'Sky Kingdom',
      bgAsset: 'assets/images/bg_level_6.png',
      minOperand: 20, maxOperand: 99, questionsToAdvance: 0, // final level
    ),
  ];

  static LevelConfig forLevel(int level) =>
      all[(level - 1).clamp(0, all.length - 1)];
}
