import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import '../data/local_storage.dart';
import '../game/difficulty.dart';
import 'game_screen.dart';

class ResultsScreen extends StatefulWidget {
  final Map<String, dynamic> summary;

  const ResultsScreen({super.key, required this.summary});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confetti;
  late AnimationController _slideIn;
  late Animation<Offset> _slide;
  bool _isNewBest = false;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(
      duration: const Duration(seconds: 2),
    );
    _slideIn = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideIn, curve: Curves.easeOut));

    _saveAndAnimate();
  }

  bool get _isPractice =>
      widget.summary['practiceMode'] as bool? ?? false;

  Future<void> _saveAndAnimate() async {
    if (!_isPractice) {
      final prev = LocalStorage.getBestScore();
      await LocalStorage.saveScore(widget.summary);
      final curr = LocalStorage.getBestScore();
      setState(() => _isNewBest = curr > prev);
    }
    _slideIn.forward();
    if (_isNewBest) _confetti.play();
  }

  @override
  void dispose() {
    _confetti.dispose();
    _slideIn.dispose();
    super.dispose();
  }

  int get _score => widget.summary['score'] as int;
  int get _correct => widget.summary['correct'] as int;
  int get _total => widget.summary['total'] as int;
  int get _bestStreak => widget.summary['bestStreak'] as int;
  double get _accuracy => widget.summary['accuracy'] as double;

  String get _grade {
    if (_accuracy >= 0.9) return 'A+';
    if (_accuracy >= 0.8) return 'A';
    if (_accuracy >= 0.7) return 'B';
    if (_accuracy >= 0.6) return 'C';
    return 'D';
  }

  Color get _gradeColor {
    if (_accuracy >= 0.8) return const Color(0xFF4CAF50);
    if (_accuracy >= 0.6) return const Color(0xFFFFC107);
    return const Color(0xFFF44336);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6C3FE8), Color(0xFF1A1A2E)],
              ),
            ),
          ),
          // Content
          SafeArea(
            child: SlideTransition(
              position: _slide,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 32),
                    if (_isPractice) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.teal.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: Colors.tealAccent, width: 1.5),
                        ),
                        child: const Text(
                          '🎓  Training Session  ·  Not Saved',
                          style: TextStyle(
                            color: Colors.tealAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      _isPractice
                          ? 'Training Done!'
                          : (_isNewBest ? '🏆 New Best!' : 'Round Over!'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Grade circle
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _gradeColor,
                        boxShadow: [
                          BoxShadow(
                            color: _gradeColor.withValues(alpha: 0.4),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _grade,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Stats card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          _Stat(
                            label: 'Score',
                            value: _score.toString(),
                            icon: '⭐',
                          ),
                          const Divider(height: 24),
                          _Stat(
                            label: 'Correct',
                            value: '$_correct / $_total',
                            icon: '✅',
                          ),
                          const Divider(height: 24),
                          _Stat(
                            label: 'Best Streak',
                            value: '${_bestStreak}x',
                            icon: '🔥',
                          ),
                          const Divider(height: 24),
                          _Stat(
                            label: 'Accuracy',
                            value:
                                '${(_accuracy * 100).toStringAsFixed(0)}%',
                            icon: '🎯',
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white38),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () => Navigator.popUntil(
                                context, (r) => r.isFirst),
                            child: const Text('Home'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber,
                              foregroundColor: const Color(0xFF1A1A2E),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 6,
                            ),
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => GameScreen(
                                    enabledOperations:
                                        Operation.values.toList(),
                                    startingLevel: 1,
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'Play Again',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 60,
              gravity: 0.25,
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
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final String icon;

  const _Stat({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[600],
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A2E),
          ),
        ),
      ],
    );
  }
}
