import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'settings.dart';

/// Soft sound effects and the lullaby. Does nothing until [init] is called
/// (so widget tests stay silent).
class Audio {
  static bool _ready = false;
  static final List<AudioPlayer> _pool = [];
  static int _next = 0;
  static AudioPlayer? _music;
  static AudioPlayer? _voice;
  static Timer? _unduck;
  static bool _musicPlaying = false;
  static bool paused = false; // app in background
  static bool sleeping = false; // goodnight screen is showing
  static final _rnd = math.Random();
  static double _lastTwinkle = 0;

  static Future<void> init() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
      for (var i = 0; i < 5; i++) {
        final p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
      final v = AudioPlayer();
      await v.setReleaseMode(ReleaseMode.stop);
      _voice = v;
      final m = AudioPlayer();
      await m.setReleaseMode(ReleaseMode.loop);
      await m.setVolume(0.35);
      _music = m;
      _ready = true;
      settings.addListener(syncMusic);
      syncMusic();
    } catch (_) {
      _ready = false;
    }
  }

  static Future<void> _safe(Future<void> Function() f) async {
    try {
      await f();
    } catch (_) {}
  }

  static void play(String name, {double volume = 0.7}) {
    if (!_ready || !settings.sounds || sleeping) return;
    final p = _pool[_next++ % _pool.length];
    _safe(() => p.play(AssetSource('sounds/$name.wav'), volume: volume));
  }

  /// A spoken clip from assets/voice (the alphabet). The lullaby gets
  /// quieter while the voice speaks.
  static void say(String name) => _speak(AssetSource('voice/$name.m4a'));

  /// A recording made by a parent (the family alphabet).
  static void sayFile(String path, {bool force = false}) => _speak(DeviceFileSource(path), force: force);

  static void _speak(Source source, {bool force = false}) {
    final v = _voice;
    if (!_ready || v == null || (!force && (!settings.sounds || sleeping))) return;
    _safe(() async {
      await _tts?.stop();
      await v.stop();
      await v.play(source, volume: 1.0);
    });
    _duck();
  }

  static FlutterTts? _tts;
  static bool? _ttsBg;

  /// Speaks Bulgarian text with the phone's own voice. Returns false when the
  /// phone has no Bulgarian voice (the caller then plays a recorded clip).
  static Future<bool> speakBg(String text, {bool force = false}) async {
    if (!_ready || (!force && (!settings.sounds || sleeping))) return true;
    try {
      final tts = _tts ??= FlutterTts();
      if (_ttsBg == null) {
        _ttsBg = (await tts.isLanguageAvailable('bg-BG')) == true;
        if (_ttsBg!) {
          await tts.setLanguage('bg-BG');
          await tts.setSpeechRate(0.38);
          await tts.setPitch(1.05);
        }
      }
      if (!_ttsBg!) return false;
      await _voice?.stop();
      await tts.stop();
      _duck();
      await tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  static void _duck() {
    final m = _music;
    if (m != null) {
      _safe(() => m.setVolume(0.1));
      _unduck?.cancel();
      _unduck = Timer(const Duration(milliseconds: 2800), () => _safe(() => m.setVolume(0.35)));
    }
  }

  /// A random soft bell; limited so fast dragging doesn't get noisy.
  static void twinkle() {
    final now = DateTime.now().millisecondsSinceEpoch / 1000;
    if (now - _lastTwinkle < 0.15) return;
    _lastTwinkle = now;
    play('twinkle${_rnd.nextInt(3) + 1}', volume: 0.5);
  }

  static void syncMusic() {
    final m = _music;
    if (!_ready || m == null) return;
    final want = settings.music && !paused && !sleeping;
    if (want && !_musicPlaying) {
      _musicPlaying = true;
      _safe(() => m.play(AssetSource('sounds/lullaby.wav'), volume: 0.35));
    } else if (!want && _musicPlaying) {
      _musicPlaying = false;
      _safe(m.pause);
    }
  }
}
