import 'difficulty.dart';

/// Tracks which level the player is currently on and when to advance.
class LevelManager {
  int _currentLevel = 1;
  int _correctAtCurrentLevel = 0;

  int get currentLevel => _currentLevel;
  LevelConfig get currentConfig => Levels.forLevel(_currentLevel);
  int get correctAtCurrentLevel => _correctAtCurrentLevel;
  bool get isMaxLevel => _currentLevel >= Levels.all.length;

  /// How many more correct answers are needed to advance (0 = already at max or final level).
  int get remainingToAdvance {
    final needed = currentConfig.questionsToAdvance;
    if (needed == 0) return 0;
    return (needed - _correctAtCurrentLevel).clamp(0, needed);
  }

  void reset({int startingLevel = 1}) {
    _currentLevel = startingLevel.clamp(1, Levels.all.length);
    _correctAtCurrentLevel = 0;
  }

  /// Call after each correct answer.
  /// Returns true if the player advanced to a new level.
  bool recordCorrect() {
    _correctAtCurrentLevel++;
    final config = currentConfig;
    if (config.questionsToAdvance > 0 &&
        _correctAtCurrentLevel >= config.questionsToAdvance &&
        !isMaxLevel) {
      _currentLevel++;
      _correctAtCurrentLevel = 0;
      return true;
    }
    return false;
  }
}
