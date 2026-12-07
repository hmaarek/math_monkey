import 'package:hive_flutter/hive_flutter.dart';

class LocalStorage {
  static const _settingsBox = 'settings';
  static const _scoresBox = 'scores';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_settingsBox);
    await Hive.openBox<Map>(_scoresBox);
  }

  // ── Settings ──────────────────────────────────────────────────────────────

  static Box get _settings => Hive.box(_settingsBox);

  static int getAge() => _settings.get('age', defaultValue: 8) as int;
  static Future<void> setAge(int age) => _settings.put('age', age);

  static bool isSoundEnabled() =>
      _settings.get('sound', defaultValue: true) as bool;
  static Future<void> setSoundEnabled(bool v) => _settings.put('sound', v);

  static bool isMusicEnabled() =>
      _settings.get('music', defaultValue: true) as bool;
  static Future<void> setMusicEnabled(bool v) => _settings.put('music', v);

  static String getPlayerName() =>
      _settings.get('name', defaultValue: 'Player') as String;
  static Future<void> setPlayerName(String name) =>
      _settings.put('name', name);

  static bool isKeyboardOnLeft() =>
      _settings.get('keyboardLeft', defaultValue: false) as bool;
  static Future<void> setKeyboardOnLeft(bool v) =>
      _settings.put('keyboardLeft', v);

  // Enabled operation indices (0=+, 1=−, 2=×, 3=÷). Default: all four.
  static List<int> getEnabledOperationIndices() {
    final raw = _settings.get('ops', defaultValue: [0, 1, 2, 3]);
    return (raw as List).cast<int>();
  }
  static Future<void> setEnabledOperationIndices(List<int> indices) =>
      _settings.put('ops', indices);

  static bool isTrainingMode() =>
      _settings.get('trainingMode', defaultValue: false) as bool;
  static Future<void> setTrainingMode(bool v) =>
      _settings.put('trainingMode', v);

  // ── Scores ────────────────────────────────────────────────────────────────

  static Box<Map> get _scores => Hive.box<Map>(_scoresBox);

  static Future<void> saveScore(Map<String, dynamic> summary) async {
    final entry = {
      ...summary,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    await _scores.add(entry);
    // Keep only the last 50 entries
    if (_scores.length > 50) {
      await _scores.deleteAt(0);
    }
  }

  static List<Map<String, dynamic>> getTopScores({int limit = 10}) {
    final all = _scores.values
        .map((m) => Map<String, dynamic>.from(m))
        .toList()
      ..sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    return all.take(limit).toList();
  }

  static int getBestScore() {
    if (_scores.isEmpty) return 0;
    return _scores.values
        .map((m) => m['score'] as int)
        .reduce((a, b) => a > b ? a : b);
  }
}
