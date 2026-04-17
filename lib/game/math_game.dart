import 'dart:async';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'question_engine.dart';
import 'difficulty.dart';
import 'score_manager.dart';
import '../audio/audio_manager.dart';

enum GamePhase { idle, playing, paused, finished }

/// Callback types so Flutter UI can react to game events.
typedef OnQuestionChange = void Function(Question q, int questionNumber);
typedef OnTimerTick = void Function(double secondsLeft, double fraction);
typedef OnAnswerResult = void Function(bool correct);
typedef OnGameFinished = void Function(Map<String, dynamic> summary);

class MathGame extends FlameGame {
  // Configuration
  static const int questionsPerRound = 10;

  DifficultyConfig config;
  final OnQuestionChange onQuestionChange;
  final OnTimerTick onTimerTick;
  final OnAnswerResult onAnswerResult;
  final OnGameFinished onGameFinished;

  final QuestionEngine _engine = QuestionEngine();
  final ScoreManager _scoreManager = ScoreManager();

  Question? _currentQuestion;
  int _questionNumber = 0;
  double _timeLeft = 0;
  bool _timeUpHandled = false;
  GamePhase _phase = GamePhase.idle;
  int _lastTickSecond = -1; // throttle tick sound to once per second

  Question? get currentQuestion => _currentQuestion;
  int get questionNumber => _questionNumber;
  GamePhase get phase => _phase;
  int get score => _scoreManager.score;

  MathGame({
    required this.config,
    required this.onQuestionChange,
    required this.onTimerTick,
    required this.onAnswerResult,
    required this.onGameFinished,
  });

  @override
  Color backgroundColor() => const Color(0x00000000); // transparent — jungle bg shows through

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Flame components (particle system background, etc.) would be added here.
  }

  void startGame() {
    _scoreManager.reset();
    _questionNumber = 0;
    _phase = GamePhase.playing;
    _nextQuestion();
  }

  void _nextQuestion() {
    if (_questionNumber >= questionsPerRound) {
      _endGame();
      return;
    }
    _questionNumber++;
    _currentQuestion = _engine.generate(config);
    _timeLeft = config.timerSeconds.toDouble();
    _timeUpHandled = false;
    _lastTickSecond = -1;
    onQuestionChange(_currentQuestion!, _questionNumber);
  }

  /// Called by Flutter UI when player taps an answer.
  void submitAnswer(int answer) {
    if (_phase != GamePhase.playing || _currentQuestion == null) return;
    final correct = answer == _currentQuestion!.correctAnswer;
    _scoreManager.recordAnswer(
      correct: correct,
      timeLeft: _timeLeft.floor(),
    );
    onAnswerResult(correct);
    if (correct) {
      AudioManager.correct();
    } else {
      AudioManager.wrong();
    }

    // Adapt difficulty every 5 questions
    if (_questionNumber % 5 == 0) {
      config = Difficulty.adapt(config, _scoreManager.accuracy);
    }

    Future.delayed(const Duration(milliseconds: 800), () {
      if (_phase == GamePhase.playing) _nextQuestion();
    });
  }

  void _endGame() {
    _phase = GamePhase.finished;
    AudioManager.gameOver();
    onGameFinished(_scoreManager.toSummary());
  }

  void pause() {
    if (_phase == GamePhase.playing) _phase = GamePhase.paused;
    pauseEngine();
  }

  void resume() {
    if (_phase == GamePhase.paused) _phase = GamePhase.playing;
    resumeEngine();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_phase != GamePhase.playing) return;

    _timeLeft = (_timeLeft - dt).clamp(0.0, double.maxFinite);
    final fraction = (_timeLeft / config.timerSeconds).clamp(0.0, 1.0);
    onTimerTick(_timeLeft, fraction);

    // Tick sound once per second (not every frame)
    final tickSecond = _timeLeft.ceil();
    if (_timeLeft <= 3 && _timeLeft > 0 && tickSecond != _lastTickSecond) {
      _lastTickSecond = tickSecond;
      AudioManager.tick();
    }

    if (_timeLeft <= 0 && !_timeUpHandled) {
      _timeUpHandled = true;
      _scoreManager.recordAnswer(correct: false, timeLeft: 0);
      onAnswerResult(false);
      AudioManager.wrong();
      Future.delayed(const Duration(seconds: 1), () {
        if (_phase == GamePhase.playing) _nextQuestion();
      });
    }
  }
}
