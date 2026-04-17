import 'package:flutter/material.dart';
import '../data/local_storage.dart';
import '../audio/audio_manager.dart';
import '../game/difficulty.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late int _age;
  late bool _sound;
  late bool _music;
  late bool _keyboardLeft;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: LocalStorage.getPlayerName());
    _age = LocalStorage.getAge();
    _sound = LocalStorage.isSoundEnabled();
    _music = LocalStorage.isMusicEnabled();
    _keyboardLeft = LocalStorage.isKeyboardOnLeft();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await LocalStorage.setPlayerName(_nameCtrl.text.trim().isEmpty
        ? 'Player'
        : _nameCtrl.text.trim());
    await LocalStorage.setAge(_age);
    AudioManager.setSoundEnabled(_sound);
    AudioManager.setMusicEnabled(_music);
    await LocalStorage.setKeyboardOnLeft(_keyboardLeft);
    if (mounted) Navigator.pop(context);
  }

  String get _difficultyLabel {
    final group = Difficulty.ageGroupFromAge(_age);
    return Difficulty.label(group);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _Section(
            title: 'Profile',
            child: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Player name',
                    labelStyle: const TextStyle(color: Colors.white54),
                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.white24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.deepPurpleAccent),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Text('Age',
                        style: TextStyle(color: Colors.white70, fontSize: 15)),
                    const Spacer(),
                    Text(
                      '$_age  ($_difficultyLabel)',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                Slider(
                  value: _age.toDouble(),
                  min: 4,
                  max: 12,
                  divisions: 8,
                  activeColor: Colors.deepPurpleAccent,
                  inactiveColor: Colors.white24,
                  label: _age.toString(),
                  onChanged: (v) => setState(() => _age = v.round()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'Gameplay',
            child: SwitchListTile(
              title: const Text('Left-handed keyboard',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text('Moves keyboard to the left in landscape',
                  style: TextStyle(color: Colors.white38, fontSize: 12)),
              secondary: const Text('🤚', style: TextStyle(fontSize: 22)),
              value: _keyboardLeft,
              activeColor: Colors.deepPurpleAccent,
              onChanged: (v) => setState(() => _keyboardLeft = v),
            ),
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'Audio',
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Sound Effects',
                      style: TextStyle(color: Colors.white)),
                  value: _sound,
                  activeColor: Colors.deepPurpleAccent,
                  onChanged: (v) => setState(() => _sound = v),
                ),
                SwitchListTile(
                  title: const Text('Background Music',
                      style: TextStyle(color: Colors.white)),
                  value: _music,
                  activeColor: Colors.deepPurpleAccent,
                  onChanged: (v) => setState(() => _music = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurpleAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: _save,
            child: const Text(
              'Save',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Colors.white38,
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
