import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  late final AudioPlayer _player;
  bool _isMuted = false;
  double _volume = 1.0;
  bool _isInitialized = false;

  // 0: Doble Bip Deportivo, 1: Chime Armónico, 2: Digital Clásico
  int _soundType = 0;

  bool get isMuted => _isMuted;
  double get volume => _volume;
  int get soundType => _soundType;

  static const List<Map<String, String>> availableSounds = [
    {
      'id': '0',
      'name': 'Doble Bip Deportivo (Recomendado)',
      'desc': 'Pip-pip enérgico de 1760Hz, nítido y audible en movimiento',
      'file': 'audio/sound_double_beep.wav',
    },
    {
      'id': '1',
      'name': 'Chime Armónico',
      'desc': 'Tono musical brillante con armónicos de campana',
      'file': 'audio/sound_chime.wav',
    },
    {
      'id': '2',
      'name': 'Digital Clásico',
      'desc': 'Tono digital limpio y penetrante de 1200Hz',
      'file': 'audio/sound_digital.wav',
    },
  ];

  Future<void> init({int initialSoundType = 0}) async {
    _soundType = initialSoundType.clamp(0, availableSounds.length - 1);
    if (_isInitialized) return;
    _player = AudioPlayer();
    _player.setReleaseMode(ReleaseMode.stop);

    // Configuración para que el sonido se escuche en el canal MULTIMEDIA de la app (no herramientas de sistema)
    final mediaContext = AudioContext(
      android: const AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: true,
        contentType: AndroidContentType.music,
        usageType: AndroidUsageType.media,
        audioFocus: AndroidAudioFocus.gainTransientMayDuck,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const {
          AVAudioSessionOptions.duckOthers,
        },
      ),
    );

    try {
      await AudioPlayer.global.setAudioContext(mediaContext);
      await _player.setAudioContext(mediaContext);
    } catch (e) {
      debugPrint('Error configurando AudioContext: $e');
    }

    _isInitialized = true;
  }

  void setSoundType(int type) {
    _soundType = type.clamp(0, availableSounds.length - 1);
  }

  void setMuted(bool muted) {
    _isMuted = muted;
  }

  void setVolume(double vol) {
    _volume = vol.clamp(0.0, 1.0);
  }

  Future<void> playPreview(int type) async {
    final idx = type.clamp(0, availableSounds.length - 1);
    final file = availableSounds[idx]['file']!;
    try {
      await _player.stop();
      await _player.setVolume(_volume);
      await _player.play(AssetSource(file));
    } catch (e) {
      debugPrint('Error reproduciendo preview: $e');
    }
  }

  Future<void> playBeepShort() async {
    if (_isMuted) return;
    try {
      final file = availableSounds[_soundType]['file']!;
      await _player.stop();
      await _player.setVolume(_volume);
      await _player.play(AssetSource(file));
    } catch (e) {
      debugPrint('Error reproduciendo beep: $e');
    }
  }

  Future<void> playBeepCountdown() async {
    if (_isMuted) return;
    try {
      await _player.stop();
      await _player.setVolume(_volume);
      await _player.play(AssetSource('audio/beep_countdown.wav'));
    } catch (e) {
      debugPrint('Error reproduciendo beep_countdown: $e');
    }
  }

  Future<void> playBeepLong() async {
    if (_isMuted) return;
    try {
      await _player.stop();
      await _player.setVolume(_volume);
      await _player.play(AssetSource('audio/beep_long.wav'));
    } catch (e) {
      debugPrint('Error reproduciendo beep_long: $e');
    }
  }

  void dispose() {
    _player.dispose();
  }
}
