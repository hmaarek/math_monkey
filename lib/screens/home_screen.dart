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
  late int _bestScore;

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
    setState(() {
      _playerName = LocalStorage.getPlayerName();
      _bestScore = LocalStorage.getBestScore();
    });
  }

  void _play() {
    AudioManager.stopBgm();
    final age = LocalStorage.getAge();
    final group = Difficulty.ageGroupFromAge(age);
    final config = Difficulty.configFor(group);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameScreen(config: config)),
    ).then((_) {
      _reload();
      AudioManager.playBgm();
    });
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

                // Push the monkey + button group down
                const Spacer(),
                const SizedBox(height: 76),

                // Monkey GIF — sized to ~42% of screen height
                Image.asset(
                  'assets/images/monkey.gif',
                  height: screenHeight * 0.52,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text(
                    '🐒',
                    style: TextStyle(fontSize: 10), //100
                  ),
                ),

                // Play Now button — raised up into the monkey by 24px
                Transform.translate(
                  offset: const Offset(0, -100),  //-24
                  child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: const Color(0xFF1A1A2E),
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 8,
                    ),
                    onPressed: _play,
                    child: const Text(
                      'Play Now',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                )), // Transform + SizedBox

                // Push version text to bottom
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
