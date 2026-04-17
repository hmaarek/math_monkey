class ScoreManager {
  int _score = 0;
  int _correct = 0;
  int _total = 0;
  int _streak = 0;
  int _bestStreak = 0;

  int get score => _score;
  int get correct => _correct;
  int get total => _total;
  int get streak => _streak;
  int get bestStreak => _bestStreak;
  double get accuracy => _total == 0 ? 0 : _correct / _total;

  static const int _basePoints = 100;
  static const int _streakBonus = 25;
  static const int _maxStreakBonus = 200;

  /// Call after each question. [timeLeft] is seconds remaining (0–timerMax).
  void recordAnswer({required bool correct, required int timeLeft}) {
    _total++;
    if (correct) {
      _correct++;
      _streak++;
      if (_streak > _bestStreak) _bestStreak = _streak;
      final bonus = (_streak * _streakBonus).clamp(0, _maxStreakBonus);
      _score += _basePoints + bonus + timeLeft * 5;
    } else {
      _streak = 0;
    }
  }

  void reset() {
    _score = 0;
    _correct = 0;
    _total = 0;
    _streak = 0;
    _bestStreak = 0;
  }

  Map<String, dynamic> toSummary() => {
        'score': _score,
        'correct': _correct,
        'total': _total,
        'bestStreak': _bestStreak,
        'accuracy': accuracy,
      };
}
