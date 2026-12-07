import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'question_engine.dart';
import 'difficulty.dart';
import 'level_manager.dart';
import 'score_manager.dart';
import '../audio/audio_manager.dart';

enum GamePhase { idle, grace, playing, lockout, levelTransition, paused, finished }

// ── Callback types ────────────────────────────────────────────────────────────

typedef OnQuestionChange    = void Function(Question q);
typedef OnTimerTick         = void Function(double secondsLeft);
typedef OnAnswerResult      = void Function(bool correct, int correctAnswer);
typedef OnGameFinished      = void Function(Map<String, dynamic> summary);
typedef OnLevelUp           = void Function(LevelConfig newLevel);
typedef OnTimeBonusAwarded  = void Function(int seconds, String reason);
typedef OnLockoutEnd        = void Function();
typedef OnGracePeriodTick   = void Function(int secondsLeft);
typedef OnGracePeriodEnd    = void Function();

// ─────────────────────────────────────────────────────────────────────────────

class MathGame extends FlameGame {

  // ── Constants ────────────────────────────────────────────────────────────

  static const double timerStart     = 40.0;
  static const double graceDuration  = 5.0;
  static const double lockoutDuration = 3.0;

  /// 11 score thresholds — each awards +20 s (fires once).
  /// Matches the original Android Math Monkey NextBonusScore array.
  static const List<int> milestones = [
    50, 120, 160, 240, 380, 640, 1020, 1560, 2300, 3280, 4520,
  ];

  /// After this score, every +500 pts awards +10 s (repeating).
  static const int repeatingBonusThreshold = 4520;
  static const int repeatingBonusInterval  = 500;

  // ── Config ───────────────────────────────────────────────────────────────

  final List<Operation> enabledOperations;
  final bool practiceMode;
  final int startingLevel;

  // ── Callbacks ────────────────────────────────────────────────────────────

  final OnQuestionChange   onQuestionChange;
  final OnTimerTick        onTimerTick;
  final OnAnswerResult     onAnswerResult;
  final OnGameFinished     onGameFinished;
  final OnLevelUp          onLevelUp;
  final OnTimeBonusAwarded onTimeBonusAwarded;
  final OnLockoutEnd       onLockoutEnd;
  final OnGracePeriodTick  onGracePeriodTick;
  final OnGracePeriodEnd   onGracePeriodEnd;

  // ── Internal state ───────────────────────────────────────────────────────

  final QuestionEngine _engine       = QuestionEngine();
  final ScoreManager   _scoreManager = ScoreManager();
  final LevelManager   _levelManager = LevelManager();

  Question? _currentQuestion;
  GamePhase _phase = GamePhase.idle;

  double _globalTimer  = timerStart;
  double _graceTimer   = graceDuration;
  double _lockoutTimer = 0.0;

  int _lastGraceSecond        = 99;
  int _lastTickSecond         = 99;
  int _nextMilestoneIndex     = 0;
  int _lastRepeatingBonusScore = repeatingBonusThreshold;

  // ── Public getters ───────────────────────────────────────────────────────

  Question?   get currentQuestion  => _currentQuestion;
  GamePhase   get phase            => _phase;
  int         get score            => _scoreManager.score;
  int         get streak           => _scoreManager.streak;
  int         get currentLevel     => _levelManager.currentLevel;
  LevelConfig get currentLevelConfig => _levelManager.currentConfig;
  double      get globalTimer      => _globalTimer;

  // ── Constructor ──────────────────────────────────────────────────────────

  MathGame({
    required this.enabledOperations,
    this.practiceMode   = false,
    this.startingLevel  = 1,
    required this.onQuestionChange,
    required this.onTimerTick,
    required this.onAnswerResult,
    required this.onGameFinished,
    required this.onLevelUp,
    required this.onTimeBonusAwarded,
    required this.onLockoutEnd,
    required this.onGracePeriodTick,
    required this.onGracePeriodEnd,
  });

  @override
  Color backgroundColor() => const Color(0x00000000); // transparent — bg image shows through

  @override
  Future<void> onLoad() async => super.onLoad();

  // ── Public API ───────────────────────────────────────────────────────────

  void startGame() {
    _scoreManager.reset();
    _levelManager.reset(startingLevel: startingLevel);
    _globalTimer            = timerStart;
    _graceTimer             = graceDuration;
    _nextMilestoneIndex     = 0;
    _lastRepeatingBonusScore = repeatingBonusThreshold;
    _lastTickSecond         = 99;
    _lastGraceSecond        = 99;
    _currentQuestion        = null;
    _phase                  = GamePhase.grace;

    onGracePeriodTick(graceDuration.ceil());
    onTimerTick(_globalTimer);
  }

  /// Called by Flutter UI when the player submits an answer.
  void submitAnswer(int answer) {
    if (_phase != GamePhase.playing || _currentQuestion == null) return;
    final q       = _currentQuestion!;
    final correct = answer == q.correctAnswer;

    if (correct) {
      _scoreManager.recordCorrect(
        q.operation,
        answerSeconds: q.elapsedSeconds,
      );

      // +1 s bonus every 3 consecutive correct answers
      if (_scoreManager.streak % 3 == 0) {
        _addTime(1, 'Streak!');
      }

      // Score milestone bonuses (checked after score update)
      _checkMilestones();

      // Level advancement
      final leveledUp = _levelManager.recordCorrect();
      _scoreManager.setLevelReached(_levelManager.currentLevel);

      onAnswerResult(true, q.correctAnswer);
      AudioManager.correct();

      if (leveledUp) {
        _phase = GamePhase.levelTransition;
        pauseEngine();
        onLevelUp(_levelManager.currentConfig);
        // game_screen calls resumeAfterLevelUp() once transition animation ends
      } else {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (_phase == GamePhase.playing) _spawnQuestion();
        });
      }
    } else {
      _scoreManager.recordWrong(q.operation);
      _lockoutTimer = lockoutDuration;
      _phase        = GamePhase.lockout;
      onAnswerResult(false, q.correctAnswer);
      AudioManager.wrong();
    }
  }

  /// Called by game_screen after the level-transition animation completes.
  void resumeAfterLevelUp() {
    if (_phase != GamePhase.levelTransition) return;
    _phase = GamePhase.playing;
    resumeEngine();
    _spawnQuestion();
  }

  void pause() {
    if (_phase == GamePhase.playing || _phase == GamePhase.lockout) {
      _phase = GamePhase.paused;
    }
    pauseEngine();
  }

  void resume() {
    if (_phase == GamePhase.paused) _phase = GamePhase.playing;
    resumeEngine();
  }

  // ── Flame update loop ────────────────────────────────────────────────────

  @override
  void update(double dt) {
    super.update(dt);

    if (_phase == GamePhase.grace) {
      _graceTimer -= dt;
      final gs = _graceTimer.ceil().clamp(0, 99);
      if (gs != _lastGraceSecond) {
        _lastGraceSecond = gs;
        onGracePeriodTick(gs);
      }
      if (_graceTimer <= 0) {
        _phase = GamePhase.playing;
        onGracePeriodEnd();
        _spawnQuestion();
      }
      onTimerTick(_globalTimer); // timer visible but frozen during grace
      return;
    }

    if (_phase == GamePhase.lockout) {
      _lockoutTimer -= dt;
      if (!practiceMode) {
        _globalTimer = (_globalTimer - dt).clamp(0.0, 999.0);
        _tickSound();
        onTimerTick(_globalTimer);
        if (_globalTimer <= 0) { _endGame(); return; }
      }
      if (_lockoutTimer <= 0) {
        _phase = GamePhase.playing;
        onLockoutEnd();
        _spawnQuestion();
      }
      return;
    }

    if (_phase == GamePhase.playing) {
      if (!practiceMode) {
        _globalTimer = (_globalTimer - dt).clamp(0.0, 999.0);
        _tickSound();
        onTimerTick(_globalTimer);
        if (_globalTimer <= 0) { _endGame(); return; }
      }
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  void _spawnQuestion() {
    _currentQuestion = _engine.generateForLevel(
      _levelManager.currentConfig,
      enabledOperations,
    );
    onQuestionChange(_currentQuestion!);
  }

  void _checkMilestones() {
    final s = _scoreManager.score;

    // Fixed milestones (+20 s each, fires once per threshold)
    while (_nextMilestoneIndex < milestones.length &&
        s >= milestones[_nextMilestoneIndex]) {
      _nextMilestoneIndex++;
      _addTime(20, '+20s');
    }

    // Repeating bonus (+10 s every 500 pts after 4520)
    if (s >= repeatingBonusThreshold) {
      while (s >= _lastRepeatingBonusScore + repeatingBonusInterval) {
        _lastRepeatingBonusScore += repeatingBonusInterval;
        _addTime(10, '+10s');
      }
    }
  }

  void _addTime(int seconds, String reason) {
    if (practiceMode) return;
    final wasInDangerZone = _globalTimer <= 5;
    _globalTimer = (_globalTimer + seconds).clamp(0.0, 999.0);
    // Reset tick-sound throttle if bonus pulled timer out of danger zone
    if (wasInDangerZone && _globalTimer > 5) _lastTickSecond = 99;
    onTimeBonusAwarded(seconds, reason);
  }

  void _tickSound() {
    final ts = _globalTimer.ceil();
    if (_globalTimer <= 5 && _globalTimer > 0 && ts != _lastTickSecond) {
      _lastTickSecond = ts;
      AudioManager.tick();
    }
  }

  void _endGame() {
    _phase = GamePhase.finished;
    AudioManager.gameOver();
    onGameFinished(_scoreManager.toSummary());
  }
}
