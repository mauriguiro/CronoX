import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lap_item.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Cronómetro
  bool getStopwatchBeepEnabled() {
    final stored = _prefs?.getBool('sw_beep_enabled');
    if (stored != null) return stored;
    // Retrocompatibilidad: si antes tenía "Sin bip" (0), inicia desactivado
    return getStopwatchBeepInterval() > 0;
  }

  Future<void> setStopwatchBeepEnabled(bool enabled) async {
    await _prefs?.setBool('sw_beep_enabled', enabled);
  }

  int getStopwatchBeepInterval() => _prefs?.getInt('sw_beep_interval') ?? 60; // 60 segundos por defecto (1 min)
  Future<void> setStopwatchBeepInterval(int seconds) async {
    await _prefs?.setInt('sw_beep_interval', seconds);
  }

  int getCustomBeepInterval() => _prefs?.getInt('sw_custom_beep_interval') ?? 45; // 45 seg por defecto
  Future<void> setCustomBeepInterval(int seconds) async {
    await _prefs?.setInt('sw_custom_beep_interval', seconds);
  }

  // Sonido seleccionado (0: Doble Pulso Pro, 1: Campana Deportiva, 2: Bip Digital Potente, 3: Alerta Triple)
  int getSoundType() => _prefs?.getInt('selected_sound_type') ?? 0;
  Future<void> setSoundType(int type) async {
    await _prefs?.setInt('selected_sound_type', type);
  }

  double getAudioVolume() => _prefs?.getDouble('audio_volume') ?? 1.0;
  Future<void> setAudioVolume(double val) async {
    await _prefs?.setDouble('audio_volume', val);
  }

  // Cuenta Regresiva
  int getCountdownDuration() => _prefs?.getInt('cd_duration_sec') ?? 300; // 5 minutos por defecto
  Future<void> setCountdownDuration(int seconds) async {
    await _prefs?.setInt('cd_duration_sec', seconds);
  }

  bool getCountdownAutoRestart() => _prefs?.getBool('cd_auto_restart') ?? false;
  Future<void> setCountdownAutoRestart(bool val) async {
    await _prefs?.setBool('cd_auto_restart', val);
  }

  bool getCountdownProximityAlert() => _prefs?.getBool('cd_proximity_alert') ?? true;
  Future<void> setCountdownProximityAlert(bool val) async {
    await _prefs?.setBool('cd_proximity_alert', val);
  }

  // Tema (Modo Oscuro / Claro)
  bool getIsDarkMode() => _prefs?.getBool('is_dark_mode') ?? true;
  Future<void> setIsDarkMode(bool val) async {
    await _prefs?.setBool('is_dark_mode', val);
  }

  // Wakelock (pantalla siempre encendida)
  bool getKeepScreenOn() => _prefs?.getBool('keep_screen_on') ?? true;
  Future<void> setKeepScreenOn(bool val) async {
    await _prefs?.setBool('keep_screen_on', val);
  }

  // Historial de vueltas (última sesión)
  List<LapItem> getLastSavedLaps() {
    final raw = _prefs?.getString('last_laps');
    if (raw == null || raw.isEmpty) return [];
    try {
      final List list = jsonDecode(raw);
      return list.map((e) => LapItem.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLastLaps(List<LapItem> laps) async {
    final jsonStr = jsonEncode(laps.map((l) => l.toJson()).toList());
    await _prefs?.setString('last_laps', jsonStr);
  }

  Future<void> clearLastLaps() async {
    await _prefs?.remove('last_laps');
  }
}
