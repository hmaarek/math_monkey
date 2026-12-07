import 'package:flame_audio/flame_audio.dart';
import '../data/local_storage.dart';

class AudioManager {
  static bool _soundEnabled = true;
  static bool _musicEnabled = true;

  static Future<void> init() async {
    _soundEnabled = LocalStorage.isSoundEnabled();
    _musicEnabled = LocalStorage.isMusicEnabled();

    // Pre-load SFX into memory so rapid-fire sounds play without delay
    try {
      await FlameAudio.audioCache.loadAll([
        'correct.mp3',
        'wrong.mp3',
        'tick.wav',
        'click.wav',
        'game_over.mp3',
        'level_up.mp3',
        'time_bonus.wav',
      ]);
    } catch (_) {}
  }

  // ── Background music ────────────────────────────────────────────────────────

  static Future<void> playBgm() async {
    if (!_musicEnabled) return;
    try { await FlameAudio.bgm.play('background.mp3', volume: 0.4); } catch (_) {}
  }

  static Future<void> playGameMusic() async {
    if (!_musicEnabled) return;
    try { await FlameAudio.bgm.play('game_music.mp3', volume: 0.4); } catch (_) {}
  }

  static void stopBgm() {
    try { FlameAudio.bgm.stop(); } catch (_) {}
  }

  // ── Sound effects ───────────────────────────────────────────────────────────
  // FlameAudio.play() uses an internal audio pool — each call gets its own
  // short-lived player that is auto-released when playback finishes.
  // .catchError() is required to silence async exceptions (try/catch alone
  // only catches synchronous throws).

  static void _sfx(String file, {double volume = 1.0}) {
    if (!_soundEnabled) return;
    FlameAudio.play(file, volume: volume).catchError((_) {});
  }

  static void correct()   => _sfx('correct.mp3');
  static void wrong()     => _sfx('wrong.mp3');
  static void tick()      => _sfx('tick.wav',       volume: 0.5);
  static void gameOver()  => _sfx('game_over.mp3');
  static void levelUp()   => _sfx('level_up.mp3');
  static void keyClick()  => _sfx('click.wav',      volume: 0.6);
  // Celebratory chime when bonus time is awarded — add assets/audio/time_bonus.wav
  static void timeBonus() => _sfx('time_bonus.wav', volume: 0.9);

  // ── Settings ────────────────────────────────────────────────────────────────

  static void setSoundEnabled(bool v) {
    _soundEnabled = v;
    LocalStorage.setSoundEnabled(v);
  }

  static void setMusicEnabled(bool v) {
    _musicEnabled = v;
    LocalStorage.setMusicEnabled(v);
    if (v) {
      playBgm();
    } else {
      stopBgm();
    }
  }

  static bool get soundEnabled => _soundEnabled;
  static bool get musicEnabled => _musicEnabled;
}
