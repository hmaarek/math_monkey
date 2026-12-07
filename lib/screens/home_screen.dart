import 'package:flutter/material.dart';
import '../audio/audio_manager.dart';
import '../data/local_storage.dart';
import '../game/difficulty.dart';
import 'game_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late String _playerName;
  late int    _bestScore;

  // ── Game-setup state ────────────────────────────────────────────────────────
  late Set<Operation> _selectedOps;
  late bool           _trainingMode;

  @override
  void initState() {
    super.initState();
    _reload();
    AudioManager.playBgm();
  }

  @override
  void dispose() {
    AudioManager.stopBgm();
    super.dispose();
  }

  void _reload() {
    final indices = LocalStorage.getEnabledOperationIndices();
    setState(() {
      _playerName   = LocalStorage.getPlayerName();
      _bestScore    = LocalStorage.getBestScore();
      _selectedOps  = indices.map((i) => Operation.values[i]).toSet();
      _trainingMode = LocalStorage.isTrainingMode();
    });
  }

  void _toggleOp(Operation op) {
    setState(() {
      if (_selectedOps.contains(op) && _selectedOps.length > 1) {
        _selectedOps.remove(op);
      } else {
        _selectedOps.add(op);
      }
    });
    LocalStorage.setEnabledOperationIndices(
      _selectedOps.map((o) => o.index).toList(),
    );
  }

  void _toggleTraining(bool v) {
    setState(() => _trainingMode = v);
    LocalStorage.setTrainingMode(v);
  }

  void _play() {
    AudioManager.stopBgm();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          enabledOperations: _selectedOps.toList(),
          startingLevel:     1,
          practiceMode:      _trainingMode,
        ),
      ),
    ).then((_) {
      _reload();
      AudioManager.playBgm();
    });
  }

  // ── Operator chip ──────────────────────────────────────────────────────────

  static const _opMeta = [
    (op: Operation.addition,       emoji: '➕', label: 'Add'),
    (op: Operation.subtraction,    emoji: '➖', label: 'Sub'),
    (op: Operation.multiplication, emoji: '✖️', label: 'Mul'),
    (op: Operation.division,       emoji: '➗', label: 'Div'),
  ];

  Widget _opChip(Operation op, String emoji, String label) {
    final on = _selectedOps.contains(op);
    return GestureDetector(
      onTap: () => _toggleOp(op),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          color: on ? Colors.amber : Colors.white.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: on ? const Color(0xFFD4A017) : Colors.white38,
            width: 2.5,
          ),
          boxShadow: on
              ? [
                  BoxShadow(
                    color: Colors.amber.withValues(alpha: 0.5),
                    blurRadius: 10,
                    spreadRadius: 1,
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: on ? const Color(0xFF3E2000) : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Setup card ─────────────────────────────────────────────────────────────

  Widget _setupCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white38, width: 1.5),
      ),
      child: Column(
        children: [
          // Operator row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _opMeta
                .map((m) => _opChip(m.op, m.emoji, m.label))
                .toList(),
          ),

          const SizedBox(height: 14),
          Divider(color: Colors.white30, height: 1),
          const SizedBox(height: 10),

          // Training mode row
          Row(
            children: [
              const Text('🎓', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Training mode',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'No timer · score not saved',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _trainingMode,
                onChanged: _toggleTraining,
                activeColor: Colors.amber,
                activeTrackColor: Colors.amber.withValues(alpha: 0.4),
                inactiveThumbColor: Colors.white54,
                inactiveTrackColor: Colors.white24,
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/home_bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const SizedBox(height: 16),

                // Top bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hi, $_playerName!',
                      style: const TextStyle(
                        color: Color(0xFF3E2000),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(color: Colors.white70, blurRadius: 4)],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.settings, color: Color(0xFF3E2000)),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ).then((_) => _reload()),
                    ),
                  ],
                ),

                // Title
                const Text(
                  'Math Monkey',
                  style: TextStyle(
                    color: Color(0xFF3E2000),
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    shadows: [
                      Shadow(color: Colors.white70, blurRadius: 8),
                      Shadow(color: Colors.white70, blurRadius: 16),
                    ],
                  ),
                ),
                const Text(
                  'Race the clock. Beat your score!',
                  style: TextStyle(
                    color: Color(0xFF3E2000),
                    fontSize: 14,
                    shadows: [Shadow(color: Colors.white60, blurRadius: 4)],
                  ),
                ),

                if (_bestScore > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '⭐ Best: $_bestScore pts',
                      style: const TextStyle(
                        color: Color(0xFF3E2000),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],

                const Spacer(),

                // Monkey
                Image.asset(
                  'assets/images/monkey.gif',
                  height: screenHeight * 0.34,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Text('🐒', style: TextStyle(fontSize: 80)),
                ),

                const SizedBox(height: 12),

                // Setup card
                _setupCard(),

                const SizedBox(height: 16),

                // Play button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _trainingMode ? Colors.teal : Colors.amber,
                      foregroundColor: const Color(0xFF1A1A2E),
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 8,
                    ),
                    onPressed: _play,
                    child: Text(
                      _trainingMode ? '🎓  Start Training' : '▶  Play Now',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),

                const Spacer(),

                const Text(
                  'Math Monkey v1.0',
                  style: TextStyle(color: Color(0x883E2000), fontSize: 12),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
