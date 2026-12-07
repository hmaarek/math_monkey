import 'difficulty.dart';

/// Per-operator answer statistics.
class OperatorStat {
  int correct = 0;
  int total = 0;

  double get accuracy => total == 0 ? 0.0 : correct / total;

  Map<String, dynamic> toMap() => {
        'correct': correct,
        'total': total,
        'accuracy': accuracy,
      };

  void reset() {
    correct = 0;
    total = 0;
  }
}

class ScoreManager {
  int _score = 0;
  int _correct = 0;
  int _total = 0;
  int _streak = 0;
  int _bestStreak = 0;
  double? _fastestAnswerSeconds;
  int _levelReached = 1;

  final Map<Operation, OperatorStat> _opStats = {
    for (final op in Operation.values) op: OperatorStat(),
  };

  // ── Getters ────────────────────────────────────────────────────────────────

  int get score => _score;
  int get correct => _correct;
  int get total => _total;
  int get streak => _streak;
  int get bestStreak => _bestStreak;
  double? get fastestAnswerSeconds => _fastestAnswerSeconds;
  int get levelReached => _levelReached;
  double get accuracy => _total == 0 ? 0.0 : _correct / _total;
  Map<Operation, OperatorStat> get operatorStats => Map.unmodifiable(_opStats);

  // ── Recording ──────────────────────────────────────────────────────────────

  /// Records a correct answer. Returns the points earned.
  int recordCorrect(Operation op, {double? answerSeconds}) {
    _total++;
    _correct++;
    _streak++;
    if (_streak > _bestStreak) _bestStreak = _streak;

    _opStats[op]!.correct++;
    _opStats[op]!.total++;

    if (answerSeconds != null) {
      if (_fastestAnswerSeconds == null ||
          answerSeconds < _fastestAnswerSeconds!) {
        _fastestAnswerSeconds = answerSeconds;
      }
    }

    final pts = op.points;
    _score += pts;
    return pts;
  }

  void recordWrong(Operation op) {
    _total++;
    _streak = 0;
    _opStats[op]!.total++;
  }

  void setLevelReached(int level) {
    if (level > _levelReached) _levelReached = level;
  }

  // ── Reset ──────────────────────────────────────────────────────────────────

  void reset() {
    _score = 0;
    _correct = 0;
    _total = 0;
    _streak = 0;
    _bestStreak = 0;
    _fastestAnswerSeconds = null;
    _levelReached = 1;
    for (final stat in _opStats.values) {
      stat.reset();
    }
  }

  // ── Summary ────────────────────────────────────────────────────────────────

  Map<String, dynamic> toSummary() => {
        'score': _score,
        'correct': _correct,
        'total': _total,
        'bestStreak': _bestStreak,
        'accuracy': accuracy,
        'fastestAnswerSeconds': _fastestAnswerSeconds,
        'levelReached': _levelReached,
        'operatorStats': {
          for (final entry in _opStats.entries)
            entry.key.name: entry.value.toMap(),
        },
      };
}
