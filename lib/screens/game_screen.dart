import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:confetti/confetti.dart';
import 'package:video_player/video_player.dart';
import '../game/math_game.dart';
import '../game/difficulty.dart';
import '../game/question_engine.dart';
import '../components/question_card.dart';
import '../components/calculator_keyboard.dart';
import '../audio/audio_manager.dart';
import '../components/banana_timer_bar.dart';
import '../data/local_storage.dart';
import 'results_screen.dart';

class GameScreen extends StatefulWidget {
  final List<Operation> enabledOperations;
  final int startingLevel;
  final bool practiceMode;

  const GameScreen({
    super.key,
    required this.enabledOperations,
    this.startingLevel = 1,
    this.practiceMode  = false,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin {
  late MathGame _game;
  late ConfettiController _confetti;

  // ── Question state ─────────────────────────────────────────────────────────
  Question? _question;
  String _input     = '';
  bool   _answered  = false;
  bool?  _lastCorrect;

  // ── Timer display ──────────────────────────────────────────────────────────
  double _globalSeconds        = MathGame.timerStart;
  double _lastDisplayedSeconds = MathGame.timerStart;

  // ── Grace period ───────────────────────────────────────────────────────────
  bool _inGrace       = true;
  int  _graceCountdown = 5;

  // ── Lockout ────────────────────────────────────────────────────────────────
  bool _inLockout = false;

  // ── Level-up overlay ───────────────────────────────────────────────────────
  bool        _showLevelUp    = false;
  LevelConfig? _newLevelConfig;

  // ── Level separator video ──────────────────────────────────────────────────
  bool _showLevelEndAnnounce = false;
  bool _showVideoSep         = false;
  VideoPlayerController? _videoCtrl;

  // ── Time-bonus flash ───────────────────────────────────────────────────────
  String _bonusText = '';
  late AnimationController _bonusAnim;
  bool _barPulsing = false;

  // ── Monkey GIF ─────────────────────────────────────────────────────────────
  // idle    → assets/images/monkey.gif
  // correct → assets/images/monkey_correct.gif
  // wrong   → assets/images/monkey_wrong.gif
  // panic   → assets/images/monkey_panic.gif  (timer ≤ 3 s)
  String _monkeyGif = 'assets/images/monkey.gif';

  // ── Streak / level info ────────────────────────────────────────────────────
  int _currentLevel = 1;
  int _streak       = 0;

  // ── Shake animation ────────────────────────────────────────────────────────
  late AnimationController _shakeCtrl;
  late Animation<double>   _shakeOffset;

  // ── Timer fraction for banana bar ─────────────────────────────────────────
  double get _timerFraction =>
      (_globalSeconds / MathGame.timerStart).clamp(0.0, 1.0);

  // ─────────────────────────────────────────────────────────────────────────────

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
      TweenSequenceItem(tween: Tween(begin: 0.0,   end: -12.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -12.0, end:  12.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin:  12.0, end: -12.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -12.0, end:   0.0), weight: 1),
    ]).animate(_shakeCtrl);

    // Starts at 1.0 so opacity = (1-value) = 0 initially — no visible glow
    _bonusAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
      value: 1.0,
    );

    _game = MathGame(
      enabledOperations:  widget.enabledOperations,
      startingLevel:      widget.startingLevel,
      practiceMode:       widget.practiceMode,
      onQuestionChange:   _onQuestionChange,
      onTimerTick:        _onTimerTick,
      onAnswerResult:     _onAnswerResult,
      onGameFinished:     _onGameFinished,
      onLevelUp:          _onLevelUp,
      onTimeBonusAwarded: _onTimeBonusAwarded,
      onLockoutEnd:       _onLockoutEnd,
      onGracePeriodTick:  _onGracePeriodTick,
      onGracePeriodEnd:   _onGracePeriodEnd,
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
    _bonusAnim.dispose();
    _videoCtrl?.dispose();
    super.dispose();
  }

  // ── Safe setState ─────────────────────────────────────────────────────────

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(fn);
    });
  }

  // ── Engine callbacks ──────────────────────────────────────────────────────

  void _onQuestionChange(Question q) {
    _safeSetState(() {
      _question    = q;
      _input       = '';
      _answered    = false;
      _lastCorrect = null;
      _inLockout   = false;
      _monkeyGif   = 'assets/images/monkey.gif';
      _streak      = _game.streak;
      _currentLevel = _game.currentLevel;
    });
  }

  void _onTimerTick(double secondsLeft) {
    // Throttle UI redraws: only update when timer changes by >0.3 s
    if ((_lastDisplayedSeconds - secondsLeft).abs() < 0.3) return;
    _lastDisplayedSeconds = secondsLeft;
    _safeSetState(() {
      _globalSeconds = secondsLeft;
      // Switch to panic GIF when timer is critical and monkey is idle
      if (secondsLeft <= 3 && _monkeyGif == 'assets/images/monkey.gif') {
        _monkeyGif = 'assets/images/monkey_panic.gif';
      }
    });
  }

  void _onAnswerResult(bool correct, int correctAnswer) {
    _safeSetState(() {
      _lastCorrect = correct;
      _monkeyGif   = correct
          ? 'assets/images/monkey_correct.gif'
          : 'assets/images/monkey_wrong.gif';
      if (!correct) _inLockout = true;
      _streak = _game.streak;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (correct) {
        _confetti.play();
      } else {
        _shakeCtrl.forward(from: 0);
        // After the wrong-answer flash, reveal the correct answer in neutral
        // purple so the player knows what they should have typed.
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted && _inLockout) {
            setState(() {
              _input       = correctAnswer.toString();
              _lastCorrect = null; // neutral purple — "this was the answer"
            });
          }
        });
      }
    });
  }

  void _onGameFinished(Map<String, dynamic> summary) {
    summary['practiceMode'] = widget.practiceMode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ResultsScreen(summary: summary)),
      );
    });
  }

  void _onLevelUp(LevelConfig newLevel) {
    _confetti.play();
    _safeSetState(() {
      _currentLevel   = newLevel.level;
      _monkeyGif      = 'assets/images/monkey_correct.gif';
      _newLevelConfig = newLevel;
    });
    // Level 1 → 2: announce end of level 1, then video, then overlay
    if (newLevel.level == 2) {
      _safeSetState(() => _showLevelEndAnnounce = true);
      Future.delayed(const Duration(seconds: 3), () {
        if (!mounted) return;
        setState(() => _showLevelEndAnnounce = false);
        _playLevelSeparatorVideo(newLevel);
      });
    } else {
      _safeSetState(() => _showLevelUp = true);
    }
  }

  Future<void> _playLevelSeparatorVideo(LevelConfig newLevel) async {
    final ctrl = VideoPlayerController.asset('assets/images/level2Sep.mp4');
    _videoCtrl = ctrl;
    await ctrl.initialize();
    ctrl.addListener(() {
      if (ctrl.value.position >= ctrl.value.duration && !ctrl.value.isPlaying) {
        _onVideoSepFinished(newLevel);
      }
    });
    _safeSetState(() => _showVideoSep = true);
    await ctrl.play();
  }

  void _onVideoSepFinished(LevelConfig newLevel) {
    _videoCtrl?.dispose();
    _videoCtrl = null;
    _safeSetState(() {
      _showVideoSep = false;
      _showLevelUp  = true;
    });
  }

  void _onContinueAfterLevelUp() {
    setState(() {
      _showLevelUp    = false;
      _newLevelConfig = null;
    });
    _game.resumeAfterLevelUp();
  }

  void _onTimeBonusAwarded(int seconds, String reason) {
    _lastDisplayedSeconds = _game.globalTimer;
    _safeSetState(() {
      _globalSeconds = _game.globalTimer;
      if (_globalSeconds > 3 &&
          _monkeyGif == 'assets/images/monkey_panic.gif') {
        _monkeyGif = 'assets/images/monkey.gif';
      }
      _bonusText = reason;
      _barPulsing = true;
    });
    _bonusAnim.forward(from: 0).then((_) {
      if (mounted) setState(() => _barPulsing = false);
    });
    AudioManager.timeBonus();
  }

  void _onLockoutEnd() {
    _safeSetState(() => _inLockout = false);
  }

  void _onGracePeriodTick(int secondsLeft) {
    _safeSetState(() => _graceCountdown = secondsLeft);
  }

  void _onGracePeriodEnd() {
    _safeSetState(() => _inGrace = false);
  }

  // ── Input handlers ────────────────────────────────────────────────────────

  void _onDigit(String d) {
    if (_answered || _inLockout || _input.length >= 4) return;
    setState(() => _input += d);
  }

  void _onBackspace() {
    if (_answered || _inLockout || _input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  void _onSubmit() {
    if (_answered || _inLockout || _input.isEmpty) return;
    final value = int.tryParse(_input);
    if (value == null) return;
    setState(() => _answered = true);
    _game.submitAnswer(value);
  }

  // ── UI helpers ────────────────────────────────────────────────────────────

  String get _progressLabel {
    final streakPart = _streak >= 3 ? ' · 🔥 $_streak' : '';
    return 'Level $_currentLevel$streakPart';
  }

  Widget _questionCardShakable() {
    return AnimatedBuilder(
      animation: _shakeOffset,
      builder: (context, child) => Transform.translate(
        offset: Offset(_shakeOffset.value, 0),
        child: child,
      ),
      child: QuestionCard(
        questionText:  _question!.text,
        input:         _input,
        answerCorrect: _lastCorrect,
        progressLabel: _progressLabel,
        isReveal:      _inLockout && _lastCorrect == null,
      ),
    );
  }

  Widget _keyboard() {
    return CalculatorKeyboard(
      input:         _input,
      onInput:       _onDigit,
      onBackspace:   _onBackspace,
      onSubmit:      _onSubmit,
      submitEnabled: _input.isNotEmpty && !_answered && !_inLockout,
    );
  }

  Widget _monkeyArea() {
    return Image.asset(
      _monkeyGif,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          const Center(child: Text('🐒', style: TextStyle(fontSize: 60))),
    );
  }

  // ── Grace-period countdown overlay ────────────────────────────────────────

  Widget _gracePeriodOverlay() {
    return Center(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, anim) =>
            ScaleTransition(scale: anim, child: child),
        child: Text(
          _graceCountdown > 0 ? '$_graceCountdown' : '!',
          key: ValueKey(_graceCountdown),
          style: const TextStyle(
            fontSize: 110,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 24,
                offset: Offset(0, 6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Per-level theme data ──────────────────────────────────────────────────

  static const List<_LevelTheme> _levelThemes = [
    _LevelTheme(color: Color(0xFF2E7D32), emoji: '🌿', message: 'Good start! Keep going!'),
    _LevelTheme(color: Color(0xFFC2185B), emoji: '🌺', message: 'Numbers are getting bigger!'),
    _LevelTheme(color: Color(0xFF1565C0), emoji: '🌊', message: 'You\'re on a roll! 🚀'),
    _LevelTheme(color: Color(0xFFBF360C), emoji: '🌋', message: 'Getting intense — stay sharp!'),
    _LevelTheme(color: Color(0xFF283593), emoji: '🌙', message: 'Almost a master! ⚡'),
    _LevelTheme(color: Color(0xFFFF6F00), emoji: '⭐', message: 'Ultimate challenge! 👑'),
  ];

  _LevelTheme get _currentTheme =>
      _levelThemes[(_currentLevel - 1).clamp(0, _levelThemes.length - 1)];

  // ── Level-up overlay ──────────────────────────────────────────────────────

  Widget _levelEndAnnounceOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.88),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '🏁',
                style: TextStyle(fontSize: 64),
              ),
              const SizedBox(height: 16),
              const Text(
                'Level 1 Complete!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Get ready for Level 2',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoSepOverlay() {
    final ctrl = _videoCtrl;
    if (ctrl == null || !ctrl.value.isInitialized) return const SizedBox.shrink();
    return Positioned.fill(
      child: GestureDetector(
        // Tap to skip
        onTap: () => _onVideoSepFinished(_newLevelConfig!),
        child: Container(
          color: Colors.black,
          alignment: Alignment.center,
          child: AspectRatio(
            aspectRatio: ctrl.value.aspectRatio,
            child: VideoPlayer(ctrl),
          ),
        ),
      ),
    );
  }

  Widget _levelUpOverlay() {
    final cfg   = _newLevelConfig;
    if (cfg == null) return const SizedBox.shrink();
    final theme = _levelThemes[(cfg.level - 1).clamp(0, _levelThemes.length - 1)];

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.75),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Stars row
              const Text('⭐  ⭐  ⭐',
                  style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),

              // Monkey celebrating
              Image.asset(
                'assets/images/monkey_correct.gif',
                height: 140,
                errorBuilder: (_, __, ___) =>
                    const Text('🐒', style: TextStyle(fontSize: 80)),
              ),
              const SizedBox(height: 20),

              // Info card
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 28),
                decoration: BoxDecoration(
                  color: theme.color,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: theme.color.withValues(alpha: 0.5),
                      blurRadius: 30,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'LEVEL UP!  ${theme.emoji}',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white70,
                          letterSpacing: 1),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Level ${cfg.level}',
                      style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1),
                    ),
                    Text(
                      cfg.name,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      theme.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 15, color: Colors.white60),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Continue button
              ElevatedButton(
                onPressed: _onContinueAfterLevelUp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: const Color(0xFF1A1A2E),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 52, vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  elevation: 8,
                ),
                child: const Text(
                  'Continue!',
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Time bonus toast ──────────────────────────────────────────────────────

  Widget _timeBonusFlash() {
    return AnimatedBuilder(
      animation: _bonusAnim,
      builder: (context, _) {
        final t = _bonusAnim.value;
        double opacity;
        double translateY;
        double scale;
        if (t <= 0.2) {
          // Slide up + scale in
          final p = t / 0.2;
          opacity    = p;
          translateY = 24 * (1 - p);
          scale      = 0.7 + 0.3 * p;
        } else if (t <= 0.72) {
          // Hold
          opacity    = 1.0;
          translateY = 0;
          scale      = 1.0;
        } else {
          // Float up + fade out
          final p = (t - 0.72) / 0.28;
          opacity    = 1.0 - p;
          translateY = -36 * p;
          scale      = 1.0;
        }
        return Positioned(
          top: 108,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, translateY),
                child: Transform.scale(
                  scale: scale,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00C853), Color(0xFF69F0AE)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00C853)
                                .withValues(alpha: 0.65),
                            blurRadius: 22,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: Text(
                        _bonusText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(color: Colors.black26, blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _trainingBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.teal.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.tealAccent, width: 1.5),
      ),
      child: const Text(
        '🎓  Training Mode  ·  No Timer',
        style: TextStyle(
          color: Colors.tealAccent,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ScoreChip(score: _game.score),
        _LevelChip(level: _currentLevel),
        IconButton(
          icon: const Icon(Icons.pause_circle, color: Colors.white70, size: 28),
          onPressed: () => _showPause(context),
        ),
      ],
    );
  }

  // ── Portrait layout ───────────────────────────────────────────────────────

  Widget _portraitLayout() {
    final screenHeight = MediaQuery.of(context).size.height;
    return SafeArea(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 12),
                _header(),
                const SizedBox(height: 8),
                if (widget.practiceMode)
                  _trainingBadge()
                else
                  BananaTimerBar(
                    fraction:    _timerFraction,
                    secondsLeft: _globalSeconds,
                    bonusPulse:  _barPulsing,
                  ),
                // Monkey — fills available space above the question card
                Expanded(child: _monkeyArea()),

                // Question card + keyboard — hidden during grace countdown
                if (!_inGrace) ...[
                  if (_question != null) _questionCardShakable(),
                  const SizedBox(height: 8),
                  if (_question != null)
                    SizedBox(
                      height: screenHeight * 0.40,
                      child: _keyboard(),
                    ),
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),

          // Grace period countdown sits on top
          if (_inGrace) _gracePeriodOverlay(),

          // End-of-level announce (1s before video)
          if (_showLevelEndAnnounce) _levelEndAnnounceOverlay(),

          // Level separator video (plays before level-up overlay)
          if (_showVideoSep) _videoSepOverlay(),

          // Level-up overlay
          if (_showLevelUp) _levelUpOverlay(),

          // Time bonus flash
          _timeBonusFlash(),
        ],
      ),
    );
  }

  // ── Landscape layout ──────────────────────────────────────────────────────

  Widget _landscapeLayout() {
    final keyboardOnLeft = LocalStorage.isKeyboardOnLeft();

    final questionPanel = Expanded(
      flex: 5,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _header(),
          const SizedBox(height: 10),
          if (widget.practiceMode)
            _trainingBadge()
          else
            BananaTimerBar(
              fraction:    _timerFraction,
              secondsLeft: _globalSeconds,
              bonusPulse:  _barPulsing,
            ),
          const SizedBox(height: 16),
          if (!_inGrace && _question != null) _questionCardShakable(),
          if (_inGrace) _gracePeriodOverlay(),
        ],
      ),
    );

    final keyboardPanel = (!_inGrace && _question != null)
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

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image (level-specific asset; tinted per level until
          // Phase 5 images are generated)
          Positioned.fill(
            child: Image.asset(
              _game.currentLevelConfig.bgAsset,
              fit: BoxFit.cover,
            ),
          ),
          // Flame game widget (transparent background)
          GameWidget(game: _game),
          // Flutter overlay
          OrientationBuilder(
            builder: (context, orientation) =>
                orientation == Orientation.portrait
                    ? _portraitLayout()
                    : _landscapeLayout(),
          ),
          // Confetti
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

  // ── Pause dialog ──────────────────────────────────────────────────────────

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

// ── Small widgets ─────────────────────────────────────────────────────────────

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

// ── Level theme data ──────────────────────────────────────────────────────────

class _LevelTheme {
  final Color  color;
  final String emoji;
  final String message;
  const _LevelTheme({
    required this.color,
    required this.emoji,
    required this.message,
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class _LevelChip extends StatelessWidget {
  final int level;
  const _LevelChip({required this.level});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Lvl $level',
        style: const TextStyle(
          color: Color(0xFF3E2000),
          fontWeight: FontWeight.w900,
          fontSize: 14,
        ),
      ),
    );
  }
}
