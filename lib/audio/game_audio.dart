import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

enum Music { menu, bina, konser, odul }

enum Sfx {
  dokun,
  onay,
  red,
  para,
  kutla,
  hafta,
  haber,
  kapi,
  alkis, //
  nota0,
  nota1,
  nota2,
  kacti
}

/// Müzik ve efektler. Ses hiçbir zaman oyunu durdurmaz: cihaz hatası yutulur.
/// Testlerde [start] çağrılmadığı için bütün çağrılar etkisizdir.
class GameAudio with WidgetsBindingObserver {
  GameAudio._();
  static final GameAudio I = GameAudio._();

  static bool effectsOn = true;
  static bool _musicOn = true;
  static bool get musicOn => _musicOn;

  bool _ready = false, _background = false, _forceResume = false;
  AudioPlayer? _music;
  Music? _wanted, _loaded;
  final Map<Sfx, AudioPlayer> _fx = {};
  Future<void> _queue = Future.value();

  Future<void> start({required bool music, required bool effects}) async {
    _musicOn = music;
    effectsOn = effects;
    WidgetsBinding.instance.addObserver(this);
    await _safe(() async {
      _music = AudioPlayer();
      await _music!.setAudioContext(AudioContext(
        android: const AudioContextAndroid(
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.gain),
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
      ));
      for (final s in Sfx.values) {
        final p = AudioPlayer();
        await p.setAudioContext(AudioContext(
          android: const AudioContextAndroid(
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none),
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
        ));
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(AssetSource('audio/fx_${s.name}.wav'));
        _fx[s] = p;
      }
    });
    _ready = true;
    _sync();
  }

  static Future<void> _safe(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      debugPrint('Ses: $e');
    }
  }

  /// Bu parçaya geçer. Aynı parça zaten çalıyorsa kesilmez.
  void music(Music m) {
    if (_wanted == m) return;
    _wanted = m;
    _sync();
  }

  void setMusicOn(bool on) {
    _musicOn = on;
    _sync();
  }

  // İstekler sıraya girer; hızlı ekran geçişlerinde son istek kazanır.
  void _sync() {
    if (!_ready) return;
    _queue = _queue.then((_) => _safe(() async {
          final p = _music;
          if (p == null) return;
          final m = _wanted;
          if (!_musicOn || _background || m == null) {
            if (p.state == PlayerState.playing) await p.pause();
            return;
          }
          if (m == _loaded) {
            if (_forceResume || p.state != PlayerState.playing) {
              await p.resume();
            }
            _forceResume = false;
            return;
          }
          await p.stop();
          await p.setReleaseMode(m == Music.konser || m == Music.odul
              ? ReleaseMode.stop
              : ReleaseMode.loop);
          await p.play(AssetSource('audio/${m.name}.wav'),
              volume: m == Music.konser ? .8 : .45);
          _loaded = m;
        }));
  }

  /// Konser şarkısını baştan başlatır; çalmaya başlayınca döner.
  Future<void> restartConcert() async {
    _wanted = Music.konser;
    if (!_ready || !_musicOn) return;
    _loaded = null;
    _sync();
    // Ses donanımı yanıt vermezse oyun yine başlar
    await _queue.timeout(const Duration(seconds: 2), onTimeout: () {});
  }

  Future<int?> positionMs() async {
    if (!_ready || !_musicOn || _loaded != Music.konser) return null;
    try {
      return (await _music?.getCurrentPosition())?.inMilliseconds;
    } catch (_) {
      return null;
    }
  }

  static void play(Sfx s) {
    if (!effectsOn || !I._ready || I._background) return;
    final p = I._fx[s];
    if (p == null) return;
    unawaited(_safe(() async {
      await p.stop();
      await p.resume();
    }));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_background) return;
      _background = false;
      // Android ses hakkını yalnızca öndeki uygulamaya verir; pencere otursun.
      Future.delayed(const Duration(milliseconds: 350), () {
        if (_background) return;
        _forceResume = true;
        _sync();
      });
    } else if (state != AppLifecycleState.inactive && !_background) {
      _background = true;
      _sync();
    }
  }
}
