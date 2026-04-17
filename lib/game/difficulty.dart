enum AgeGroup { young, middle, older }

enum Operation { addition, subtraction, multiplication, division }

class DifficultyConfig {
  final AgeGroup ageGroup;
  final List<Operation> operations;
  final int maxOperand;
  final int timerSeconds;

  const DifficultyConfig({
    required this.ageGroup,
    required this.operations,
    required this.maxOperand,
    required this.timerSeconds,
  });
}

class Difficulty {
  static AgeGroup ageGroupFromAge(int age) {
    if (age <= 6) return AgeGroup.young;
    if (age <= 9) return AgeGroup.middle;
    return AgeGroup.older;
  }

  static DifficultyConfig configFor(AgeGroup group) {
    switch (group) {
      case AgeGroup.young:
        return const DifficultyConfig(
          ageGroup: AgeGroup.young,
          operations: [Operation.addition, Operation.subtraction],
          maxOperand: 10,
          timerSeconds: 15,
        );
      case AgeGroup.middle:
        return const DifficultyConfig(
          ageGroup: AgeGroup.middle,
          operations: [
            Operation.addition,
            Operation.subtraction,
            Operation.multiplication,
          ],
          maxOperand: 20,
          timerSeconds: 12,
        );
      case AgeGroup.older:
        return const DifficultyConfig(
          ageGroup: AgeGroup.older,
          operations: [
            Operation.addition,
            Operation.subtraction,
            Operation.multiplication,
            Operation.division,
          ],
          maxOperand: 50,
          timerSeconds: 10,
        );
    }
  }

  /// Adapt difficulty based on recent performance (0.0–1.0 accuracy).
  static DifficultyConfig adapt(DifficultyConfig current, double accuracy) {
    if (accuracy >= 0.8 && current.ageGroup != AgeGroup.older) {
      final nextGroup = AgeGroup.values[current.ageGroup.index + 1];
      return configFor(nextGroup);
    }
    if (accuracy < 0.4 && current.ageGroup != AgeGroup.young) {
      final prevGroup = AgeGroup.values[current.ageGroup.index - 1];
      return configFor(prevGroup);
    }
    return current;
  }

  static String label(AgeGroup group) {
    switch (group) {
      case AgeGroup.young:
        return 'Easy';
      case AgeGroup.middle:
        return 'Medium';
      case AgeGroup.older:
        return 'Hard';
    }
  }
}
