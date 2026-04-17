import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:confetti/confetti.dart';
import '../game/math_game.dart';
import '../game/difficulty.dart';
import '../game/question_engine.dart';
import '../components/question_card.dart';
import '../components/calculator_keyboard.dart';
import '../audio/audio_manager.dart';
import '../components/timer_bar.dart';      // original — swap back if needed
import '../components/vine_timer_bar.dart'; // vine option — swap back if needed
import '../components/banana_timer_bar.dart';
import '../data/local_storage.dart';
import 'results_screen.dart';

class GameScreen extends StatefulWidget {
  final DifficultyConfig config;

  const GameScreen({super.key, required this.config});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late MathGame _game;
  late ConfettiController _confetti;

  Question? _question;
  int _questionNumber = 1;
  double _timerFraction = 1.0;
  double _secondsLeft = 0;

  String _input = '';
  bool _answered = false;
  bool? _lastCorrect;

  double _lastDisplayedFraction = 1.0; // throttle timer redraws
  bool _showBananas = true;
  bool _timeExpired = false;

  // Monkey GIF state
  // idle    → assets/images/monkey.gif        (same as home screen)
  // correct → assets/images/monkey_correct.gif
  // wrong   → assets/images/monkey_wrong.gif
  // panic   → assets/images/monkey_panic.gif  (timer ≤ 3s)
  String _monkeyGif = 'assets/images/monkey.gif';

  late AnimationController _shakeCtrl;
  late Animation<double> _shakeOffset;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(
      duration: const Duration(milliseconds: 800),
    );

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeOffset = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -12.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -12.0, end: 12.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 12.0, end: -12.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -12.0, end: 0.0), weight: 1),
    ]).animate(_shakeCtrl);

    _game = MathGame(
      config: widget.config,
      onQuestionChange: _onQuestionChange,
      onTimerTick: _onTimerTick,
      onAnswerResult: _onAnswerResult,
      onGameFinished: _onGameFinished,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _game.startGame();
      AudioManager.playGameMusic();
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(fn);
    });
  }

  void _onQuestionChange(Question q, int number) {
    _safeSetState(() {
      _question = q;
      _questionNumber = number;
      _input = '';
      _answered = false;
      _lastCorrect = null;
      _monkeyGif = 'assets/images/monkey.gif';
      _showBananas = true;
      _timeExpired = false;
      _lastDisplayedFraction = 1.0;
    });
  }

  void _onTimerTick(double secondsLeft, double fraction) {
    // Only redraw when fraction changes by >2% — keeps UI at ~20fps instead of 60fps
    if ((_lastDisplayedFraction - fraction).abs() < 0.02) return;
    _lastDisplayedFraction = fraction;
    _safeSetState(() {
      _secondsLeft = secondsLeft;
      _timerFraction = fraction;
      // Switch to panic GIF when timer is low and monkey is idle
      if (secondsLeft <= 3 && _monkeyGif == 'assets/images/monkey.gif') {
        _monkeyGif = 'assets/images/monkey_panic.gif';
      }
    });
  }

  void _onAnswerResult(bool correct) {
    // If wrong and user never submitted → time ran out
    final timedOut = !correct && !_answered;
    _safeSetState(() {
      _lastCorrect = correct;
      _monkeyGif = correct
          ? 'assets/images/monkey_correct.gif'
          : 'assets/images/monkey_wrong.gif';
      if (timedOut) {
        _showBananas = false;
        _timeExpired = true;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (correct) {
        _confetti.play();
      } else {
        _shakeCtrl.forward(from: 0);
      }
    });
  }

  void _onGameFinished(Map<String, dynamic> summary) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ResultsScreen(summary: summary)),
      );
    });
  }

  void _onDigit(String d) {
    if (_answered) return;
    if (_input.length >= 4) return;
    setState(() => _input += d);
  }

  void _onBackspace() {
    if (_answered || _input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  void _onSubmit() {
    if (_answered || _input.isEmpty) return;
    final value = int.tryParse(_input);
    if (value == null) return;
    setState(() => _answered = true);
    _game.submitAnswer(value);
  }

  Widget _questionCardShakable() {
    return AnimatedBuilder(
      animation: _shakeOffset,
      builder: (context, child) => Transform.translate(
        offset: Offset(_shakeOffset.value, 0),
        child: child,
      ),
      child: QuestionCard(
        questionText: _question!.text,
        questionNumber: _questionNumber,
        totalQuestions: MathGame.questionsPerRound,
        input: _input,
        answerCorrect: _lastCorrect,
      ),
    );
  }

  Widget _keyboard() {
    return CalculatorKeyboard(
      input: _input,
      onInput: _onDigit,
      onBackspace: _onBackspace,
      onSubmit: _onSubmit,
      submitEnabled: _input.isNotEmpty && !_answered,
    );
  }

  // ── Reactive monkey ────────────────────────────────────────────────────────
  Widget _monkeyArea() {
    return Image.asset(
      _monkeyGif,
      fit: BoxFit.contain,
      // Falls back to emoji if GIF not found yet (monkey_correct/wrong/panic)
      errorBuilder: (_, __, ___) => const Center(
        child: Text('🐒', style: TextStyle(fontSize: 60)),
      ),
    );
  }

  // ── Portrait layout ────────────────────────────────────────────────────────
  Widget _portraitLayout() {
    final screenHeight = MediaQuery.of(context).size.height;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 12),
            _header(),
            const SizedBox(height: 8),
            if (_showBananas)
              BananaTimerBar(fraction: _timerFraction, secondsLeft: _secondsLeft)
            else
              const SizedBox(height: 48),

            // ── Reactive monkey ────────────────────────────────────────────
            Expanded(child: _monkeyArea()),

            // ── Question card sits just above the keyboard ─────────────────
            if (_question != null && !_timeExpired) _questionCardShakable(),
            const SizedBox(height: 8),

            // ── Keyboard ───────────────────────────────────────────────────
            if (_question != null && !_timeExpired)
              SizedBox(
                height: screenHeight * 0.40,
                child: _keyboard(),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // ── Landscape layout ───────────────────────────────────────────────────────
  Widget _landscapeLayout() {
    final keyboardOnLeft = LocalStorage.isKeyboardOnLeft();

    final questionPanel = Expanded(
      flex: 5,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _header(),
          const SizedBox(height: 10),
          BananaTimerBar(fraction: _timerFraction, secondsLeft: _secondsLeft),
          const SizedBox(height: 16),
          if (_question != null) _questionCardShakable(),
        ],
      ),
    );

    final keyboardPanel = _question != null
        ? Expanded(flex: 4, child: _keyboard())
        : const SizedBox.shrink();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: keyboardOnLeft
              ? [keyboardPanel, const SizedBox(width: 16), questionPanel]
              : [questionPanel, const SizedBox(width: 16), keyboardPanel],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ScoreChip(score: _game.score),
        IconButton(
          icon: const Icon(Icons.pause_circle,
              color: Colors.white70, size: 28),
          onPressed: () => _showPause(context),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Jungle background
          Positioned.fill(
            child: Image.asset(
              'assets/images/jungle_bg.png',
              fit: BoxFit.cover,
            ),
          ),
          // Flame game widget (transparent bg — jungle image shows through)
          GameWidget(game: _game),
          OrientationBuilder(
            builder: (context, orientation) =>
                orientation == Orientation.portrait
                    ? _portraitLayout()
                    : _landscapeLayout(),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 30,
              gravity: 0.3,
              colors: const [
                Colors.amber,
                Colors.deepPurple,
                Colors.green,
                Colors.pink,
                Colors.blue,
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPause(BuildContext context) {
    _game.pause();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Game Paused'),
        content: const Text('Take a breather!'),
        actions: [
          TextButton(
            child: const Text('Quit'),
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
          ),
          ElevatedButton(
            child: const Text('Resume'),
            onPressed: () {
              Navigator.pop(context);
              _game.resume();
            },
          ),
        ],
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  final int score;
  const _ScoreChip({required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '⭐ $score',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }
}
