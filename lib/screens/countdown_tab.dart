import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/lap_item.dart';
import '../services/audio_service.dart';
import '../services/background_service.dart';
import '../services/storage_service.dart';
import '../widgets/digital_display.dart';
import '../widgets/hold_repeat_button.dart';

class CountdownTab extends StatefulWidget {
  const CountdownTab({super.key});

  @override
  State<CountdownTab> createState() => _CountdownTabState();
}

class _CountdownTabState extends State<CountdownTab> with AutomaticKeepAliveClientMixin {
  // Configuración de tiempo (D : H : M : S)
  int _configuredDays = 0;
  int _configuredHours = 0;
  int _configuredMinutes = 5;
  int _configuredSeconds = 0;

  int get _totalConfiguredSeconds =>
      (_configuredDays * 86400) +
      (_configuredHours * 3600) +
      (_configuredMinutes * 60) +
      _configuredSeconds;

  Duration _remaining = const Duration(minutes: 5);
  bool _isRunning = false;
  Timer? _timer;
  DateTime? _targetEndTime;

  // Opciones solicitadas por el usuario
  bool _autoRestart = false;      // Reinicio automático vs quedar en cero
  bool _proximityAlert = true;    // Alerta de proximidad 5..4..3..2 y 0 largo
  int _lastProximitySecondFired = -1;
  int _restartCount = 0;          // Contador de veces que se reinició en automático

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final storage = StorageService();
    await storage.init();
    if (mounted) {
      final totalSec = storage.getCountdownDuration();
      final autoRestart = storage.getCountdownAutoRestart();
      final proximityAlert = storage.getCountdownProximityAlert();

      setState(() {
        _configuredDays = totalSec ~/ 86400;
        final rem = totalSec % 86400;
        _configuredHours = rem ~/ 3600;
        _configuredMinutes = (rem % 3600) ~/ 60;
        _configuredSeconds = rem % 60;
        _autoRestart = autoRestart;
        _proximityAlert = proximityAlert;
        _remaining = Duration(seconds: totalSec);
      });
    }
  }

  void _saveSettings() {
    final totalSec = _totalConfiguredSeconds;
    final storage = StorageService();
    storage.setCountdownDuration(totalSec);
    storage.setCountdownAutoRestart(_autoRestart);
    storage.setCountdownProximityAlert(_proximityAlert);
  }

  void _start() {
    if (_totalConfiguredSeconds <= 0 && _remaining <= Duration.zero) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configura un tiempo mayor a 0 segundos para iniciar.'),
          backgroundColor: Color(0xFFEF4444),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_remaining == Duration.zero) {
      _remaining = Duration(seconds: _totalConfiguredSeconds);
    }
    if (_remaining == Duration.zero) return;

    _isRunning = true;
    _lastProximitySecondFired = -1;
    _targetEndTime = DateTime.now().add(_remaining);

    WakelockPlus.enable();

    BackgroundService().startService(
      title: 'CronoX v1.1 - Cuenta Regresiva',
      text: 'Restante: ${LapItem.formatDuration(_remaining, showMilliseconds: false)}',
    );

    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) return;
      final now = DateTime.now();
      final diff = _targetEndTime!.difference(now);

      if (diff <= Duration.zero) {
        _handleCountdownFinished();
      } else {
        final currentSec = diff.inSeconds;

        // Alerta de proximidad: bip cada segundo faltando 5, 4, 3, 2
        if (_proximityAlert && currentSec <= 5 && currentSec >= 2 && currentSec != _lastProximitySecondFired) {
          _lastProximitySecondFired = currentSec;
          AudioService().playBeepCountdown();
        }

        // Actualizar notificación en segundo plano periódicamente
        if (timer.tick % 10 == 0) {
          BackgroundService().updateNotification(
            title: 'CronoX v1.1 - Cuenta Regresiva',
            text: 'Restante: ${LapItem.formatDuration(diff, showMilliseconds: false)}',
          );
        }

        setState(() {
          _remaining = diff;
        });
      }
    });

    setState(() {});
  }

  void _handleCountdownFinished() {
    // Al llegar a cero: bip más largo solicitado
    AudioService().playBeepLong();

    if (_autoRestart) {
      // Reinicio automático con conteo de reinicios
      _restartCount++;
      _remaining = Duration(seconds: _totalConfiguredSeconds);
      _targetEndTime = DateTime.now().add(_remaining);
      _lastProximitySecondFired = -1;

      BackgroundService().updateNotification(
        title: 'CronoX v1.1 - Reinicio Automático (#$_restartCount)',
        text: 'Reinicio #$_restartCount. Restante: ${LapItem.formatDuration(_remaining, showMilliseconds: false)}',
      );

      setState(() {});
    } else {
      // Quedar en cero
      _timer?.cancel();
      _isRunning = false;
      _remaining = Duration.zero;

      BackgroundService().updateNotification(
        title: 'CronoX v1.1 - ¡Tiempo Cumplido!',
        text: 'La cuenta regresiva ha llegado a cero.',
      );

      setState(() {});
    }
  }

  void _pause() {
    if (!_isRunning) return;

    _timer?.cancel();
    _isRunning = false;

    BackgroundService().updateNotification(
      title: 'CronoX v1.1 - Pausado',
      text: 'Pausado en: ${LapItem.formatDuration(_remaining, showMilliseconds: false)}',
    );

    setState(() {});
  }

  void _reset() {
    _timer?.cancel();
    _isRunning = false;
    _lastProximitySecondFired = -1;
    _restartCount = 0; // Se reinicia el conteo de reinicios

    BackgroundService().stopService();

    setState(() {
      _remaining = Duration(seconds: _totalConfiguredSeconds);
    });
  }

  void _adjustTime({
    int deltaDays = 0,
    int deltaHours = 0,
    int deltaMinutes = 0,
    int deltaSeconds = 0,
  }) {
    if (_isRunning) return;

    setState(() {
      int days = _configuredDays + deltaDays;
      int hours = _configuredHours + deltaHours;
      int minutes = _configuredMinutes + deltaMinutes;
      int seconds = _configuredSeconds + deltaSeconds;

      // Desbordes ascendentes inteligentes
      if (seconds > 59) {
        minutes += seconds ~/ 60;
        seconds %= 60;
      }
      if (minutes > 59) {
        hours += minutes ~/ 60;
        minutes %= 60;
      }
      // "en caso de incrementar más de 24h que mida por días"
      if (hours >= 24) {
        days += hours ~/ 24;
        hours %= 24;
      }

      // Límites estrictamente no negativos (ningún valor puede ser menor a cero)
      if (seconds < 0) seconds = 0;
      if (minutes < 0) minutes = 0;
      if (hours < 0) {
        if (days > 0) {
          days -= 1;
          hours = 23;
        } else {
          hours = 0;
        }
      }
      if (days < 0) days = 0;

      _configuredDays = days.clamp(0, 99);
      _configuredHours = hours.clamp(0, 23);
      _configuredMinutes = minutes.clamp(0, 59);
      _configuredSeconds = seconds.clamp(0, 59);

      // Ahora se permite dejar los minutos en 0 y cualquier valor deseado
      _remaining = Duration(seconds: _totalConfiguredSeconds);
    });

    _saveSettings();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isPaused = !_isRunning && _remaining < Duration(seconds: _totalConfiguredSeconds) && _remaining > Duration.zero;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pantalla digital principal
          DigitalDisplay(
            duration: _remaining,
            showMilliseconds: false,
            primaryColor: const Color(0xFFF59E0B), // Ámbar dinámico
            accentColor: const Color(0xFFEF4444),  // Rojo alerta
          ),

          // Tarjeta del contador de reinicios (cuando está en automático o hay reinicios acumulados)
          if (_autoRestart || _restartCount > 0) ...[
            const SizedBox(height: 12),
            _buildRestartCounterCard(isDark),
          ],

          const SizedBox(height: 16),

          // Selector / Ajuste de tiempo inicial (D : H : M : S)
          if (!_isRunning && !isPaused) _buildTimeAdjuster(isDark),

          const SizedBox(height: 16),

          // Opciones de configuración (Reinicio automático y Alerta proximidad)
          _buildConfigurationCards(isDark),

          const SizedBox(height: 20),

          // Botones de Control (Reinicio, Iniciar / Pausar / Continuar)
          _buildControlButtons(isPaused: isPaused),
        ],
      ),
    );
  }

  Widget _buildRestartCounterCard(bool isDark) {
    final hasRestarts = _restartCount > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasRestarts ? const Color(0xFF10B981) : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
          width: 1.5,
        ),
        boxShadow: hasRestarts
            ? [
                BoxShadow(
                  color: const Color(0xFF10B981).withAlpha(35),
                  blurRadius: 12,
                  spreadRadius: 1,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (hasRestarts ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withAlpha(35),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.replay_rounded,
              size: 22,
              color: hasRestarts ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REINICIOS AUTOMÁTICOS',
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _restartCount == 0
                      ? 'Reinicio automático activo (esperando 1° ciclo)'
                      : '$_restartCount ${_restartCount == 1 ? 'reinicio completado' : 'reinicios completados'}',
                  style: TextStyle(
                    color: hasRestarts ? const Color(0xFF10B981) : (isDark ? Colors.white70 : const Color(0xFF334155)),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasRestarts ? const Color(0xFF10B981).withAlpha(120) : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '#',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  '$_restartCount',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: hasRestarts ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeAdjuster(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tune_rounded, size: 18, color: Color(0xFFF59E0B)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Configurar Descuento (DÍAS : H : M : S)',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTimeUnitAdjuster(
                  'DÍAS',
                  _configuredDays,
                  (d) => _adjustTime(deltaDays: d),
                  accentColor: const Color(0xFFFACC15),
                  isDark: isDark,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(':', style: TextStyle(color: Color(0xFFFACC15), fontSize: 24, fontWeight: FontWeight.bold)),
                ),
                _buildTimeUnitAdjuster(
                  'HORAS',
                  _configuredHours,
                  (d) => _adjustTime(deltaHours: d),
                  isDark: isDark,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(':', style: TextStyle(color: Color(0xFFF59E0B), fontSize: 24, fontWeight: FontWeight.bold)),
                ),
                _buildTimeUnitAdjuster(
                  'MINUTOS',
                  _configuredMinutes,
                  (d) => _adjustTime(deltaMinutes: d),
                  isDark: isDark,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(':', style: TextStyle(color: Color(0xFFF59E0B), fontSize: 24, fontWeight: FontWeight.bold)),
                ),
                _buildTimeUnitAdjuster(
                  'SEGUNDOS',
                  _configuredSeconds,
                  (d) => _adjustTime(deltaSeconds: d),
                  isDark: isDark,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Botones rápidos de ajuste (+30s, +1m, +5m, +10m, +1h, +1d, Limpiar)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              _buildQuickButton('+30 seg', () => _adjustTime(deltaSeconds: 30), isDark: isDark),
              _buildQuickButton('+1 min', () => _adjustTime(deltaMinutes: 1), isDark: isDark),
              _buildQuickButton('+5 min', () => _adjustTime(deltaMinutes: 5), isDark: isDark),
              _buildQuickButton('+10 min', () => _adjustTime(deltaMinutes: 10), isDark: isDark),
              _buildQuickButton('+1 hora', () => _adjustTime(deltaHours: 1), isDark: isDark),
              _buildQuickButton('+1 día', () => _adjustTime(deltaDays: 1), isDark: isDark),
              _buildQuickButton('Limpiar a 0', () {
                setState(() {
                  _configuredDays = 0;
                  _configuredHours = 0;
                  _configuredMinutes = 0;
                  _configuredSeconds = 0;
                  _remaining = Duration.zero;
                });
                _saveSettings();
              }, isDanger: true, isDark: isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeUnitAdjuster(
    String label,
    int value,
    Function(int) onAdjust, {
    Color accentColor = const Color(0xFFF59E0B),
    required bool isDark,
  }) {
    return Column(
      children: [
        HoldRepeatButton(
          onTrigger: () => onAdjust(1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Icon(Icons.keyboard_arrow_up, color: accentColor, size: 30),
          ),
        ),
        Container(
          width: 58,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
          ),
          child: Text(
            value.toString().padLeft(2, '0'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: accentColor == const Color(0xFFFACC15)
                  ? const Color(0xFFFACC15)
                  : (isDark ? Colors.white : const Color(0xFF0F172A)),
            ),
          ),
        ),
        HoldRepeatButton(
          onTrigger: () => onAdjust(-1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Icon(Icons.keyboard_arrow_down, color: accentColor, size: 30),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: accentColor == const Color(0xFFFACC15)
                ? const Color(0xFFFACC15)
                : const Color(0xFF64748B),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickButton(String label, VoidCallback onTap, {bool isDanger = false, required bool isDark}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDanger
              ? const Color(0xFFEF4444).withAlpha(38)
              : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDanger
                ? const Color(0xFFEF4444).withAlpha(128)
                : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isDanger
                ? const Color(0xFFDC2626)
                : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155)),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildConfigurationCards(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
      ),
      child: Column(
        children: [
          // Switch 1: Reinicio automático vs quedar en cero
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Reinicio Automático',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              _autoRestart
                  ? 'Al llegar a 0 vuelve a empezar en ciclo continuo'
                  : 'Se detiene en cero al terminar',
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
            secondary: Icon(
              Icons.repeat_rounded,
              color: _autoRestart ? const Color(0xFF10B981) : const Color(0xFF64748B),
            ),
            activeThumbColor: const Color(0xFF10B981),
            value: _autoRestart,
            onChanged: (val) {
              setState(() => _autoRestart = val);
              _saveSettings();
            },
          ),

          Divider(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0), height: 16),

          // Switch 2: Alerta de proximidad (5..4..3..2..0)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Alerta de Proximidad',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Bip cada segundo faltando 5 (5..4..3..2) y bip largo en 0',
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
            secondary: Icon(
              Icons.notification_important_outlined,
              color: _proximityAlert ? const Color(0xFFF59E0B) : const Color(0xFF64748B),
            ),
            activeThumbColor: const Color(0xFFF59E0B),
            value: _proximityAlert,
            onChanged: (val) {
              setState(() => _proximityAlert = val);
              _saveSettings();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons({required bool isPaused}) {
    return Row(
      children: [
        // Botón REINICIAR (Reset)
        Expanded(
          flex: 1,
          child: ElevatedButton(
            onPressed: (_remaining != Duration(seconds: _totalConfiguredSeconds)) ? _reset : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF334155),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF1E293B).withAlpha(128),
              disabledForegroundColor: const Color(0xFF64748B),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.refresh, size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Reinicio',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        // Botón INICIAR / PAUSAR / CONTINUAR
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: _isRunning ? _pause : _start,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isRunning
                  ? const Color(0xFFE11D48)
                  : (isPaused ? const Color(0xFFF59E0B) : const Color(0xFF059669)),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isRunning
                        ? Icons.pause_rounded
                        : (isPaused ? Icons.play_arrow_rounded : Icons.play_arrow_rounded),
                    size: 22,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isRunning
                        ? 'Pausar'
                        : (isPaused ? 'Continuar' : 'Iniciar'),
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
