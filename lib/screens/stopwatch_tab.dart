import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/lap_item.dart';
import '../services/audio_service.dart';
import '../services/background_service.dart';
import '../services/storage_service.dart';
import '../widgets/digital_display.dart';
import '../widgets/hold_repeat_button.dart';
import '../widgets/lap_list.dart';

class StopwatchTab extends StatefulWidget {
  const StopwatchTab({super.key});

  @override
  State<StopwatchTab> createState() => _StopwatchTabState();
}

class _StopwatchTabState extends State<StopwatchTab> with AutomaticKeepAliveClientMixin {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  // Frecuencia de avisos (en segundos)
  bool _beepEnabled = true;
  int _beepIntervalSec = 60; // Por defecto: 1 minuto
  int _customIntervalSec = 45; // Intervalo personalizado
  int _lastBeepIntervalIndex = 0;

  // Laps / Vueltas
  final List<LapItem> _laps = [];
  Duration _previousLapTotalTime = Duration.zero;

  // Opciones
  bool _keepScreenAwake = true;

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
      final savedInterval = storage.getStopwatchBeepInterval();
      setState(() {
        _beepEnabled = storage.getStopwatchBeepEnabled();
        _beepIntervalSec = savedInterval > 0 ? savedInterval : 60;
        _customIntervalSec = storage.getCustomBeepInterval();
        _keepScreenAwake = storage.getKeepScreenOn();
        _laps.addAll(storage.getLastSavedLaps());
        if (_laps.isNotEmpty) {
          _previousLapTotalTime = _laps.last.totalTime;
        }
      });
      if (_keepScreenAwake) {
        WakelockPlus.enable();
      }
    }
  }

  void _start() {
    if (_stopwatch.isRunning) return;

    _stopwatch.start();
    if (_keepScreenAwake) WakelockPlus.enable();

    // Iniciar servicio en segundo plano para que no se congele al bloquear la pantalla
    BackgroundService().startService(
      title: 'CronoX v1.3 - Cronómetro',
      text: 'Corriendo: ${LapItem.formatDuration(_stopwatch.elapsed, showMilliseconds: false)}',
    );

    // Temporizador a 33ms (~30 FPS) para actualización suave y precisa de centésimas
    _timer = Timer.periodic(const Duration(milliseconds: 33), (timer) {
      if (!mounted) return;
      final currentElapsed = _stopwatch.elapsed;

      // Comprobar aviso de frecuencia sonora
      if (_beepEnabled && _beepIntervalSec > 0) {
        final currentIntervalIndex = currentElapsed.inSeconds ~/ _beepIntervalSec;
        if (currentIntervalIndex > _lastBeepIntervalIndex && currentIntervalIndex > 0) {
          _lastBeepIntervalIndex = currentIntervalIndex;
          AudioService().playBeepShort();
        }
      }

      // Actualizar notificación en segundo plano cada segundo
      if (timer.tick % 30 == 0) {
        BackgroundService().updateNotification(
          title: 'CronoX v1.3 - Cronómetro',
          text: 'Corriendo: ${LapItem.formatDuration(currentElapsed, showMilliseconds: false)}',
        );
      }

      setState(() {
        _elapsed = currentElapsed;
      });
    });

    setState(() {});
  }

  void _pause() {
    if (!_stopwatch.isRunning) return;

    _stopwatch.stop();
    _timer?.cancel();

    BackgroundService().updateNotification(
      title: 'CronoX v1.3 - Pausado',
      text: 'Tiempo: ${LapItem.formatDuration(_elapsed, showMilliseconds: false)}',
    );

    setState(() {});
  }

  void _reset() {
    _stopwatch.stop();
    _stopwatch.reset();
    _timer?.cancel();

    BackgroundService().stopService();

    setState(() {
      _elapsed = Duration.zero;
      _lastBeepIntervalIndex = 0;
      _previousLapTotalTime = Duration.zero;
    });
  }

  void _addLap() {
    if (!_stopwatch.isRunning && _elapsed == Duration.zero) return;

    final currentTotal = _elapsed;
    final lapTime = currentTotal - _previousLapTotalTime;
    _previousLapTotalTime = currentTotal;

    final newLap = LapItem(
      number: _laps.length + 1,
      lapTime: lapTime,
      totalTime: currentTotal,
    );

    setState(() {
      _laps.add(newLap);
    });

    StorageService().saveLastLaps(_laps);
    AudioService().playBeepShort();
  }

  void _clearLaps() {
    setState(() {
      _laps.clear();
      _previousLapTotalTime = Duration.zero;
    });
    StorageService().clearLastLaps();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isRunning = _stopwatch.isRunning;
    final isPaused = !isRunning && _elapsed > Duration.zero;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Sección superior fija: Display, Selector de frecuencia y Botones de control (SIEMPRE VISIBLES)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pantalla digital principal
              DigitalDisplay(
                duration: _elapsed,
                showMilliseconds: true,
                primaryColor: const Color(0xFF00E5FF), // Cyan deportivo
                accentColor: const Color(0xFF76FF03),  // Verde neón
              ),

              const SizedBox(height: 10),

              // Selector de frecuencia de bip sonoro (sin desborde)
              _buildFrequencySelector(isDark),

              const SizedBox(height: 12),

              // Botonera de control fija (sin salto de línea y siempre al frente)
              _buildControlButtons(isRunning: isRunning, isPaused: isPaused, isDark: isDark),
            ],
          ),
        ),

        // Lista de Vueltas / Segmentos (inferior con scroll independiente)
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0B132B) : Colors.white,
              border: Border(top: BorderSide(color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0), width: 1.5)),
            ),
            child: LapList(
              laps: _laps,
              onClear: _clearLaps,
              targetIntervalSec: _beepEnabled ? _beepIntervalSec : 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFrequencySelector(bool isDark) {
    const standardVals = [30, 60, 120, 300];
    final isCustomActive = _beepEnabled && _beepIntervalSec > 0 && !standardVals.contains(_beepIntervalSec);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _beepEnabled
              ? (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _beepEnabled ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                size: 18,
                color: _beepEnabled ? const Color(0xFF38BDF8) : const Color(0xFF64748B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aviso sonoro periódico',
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _beepEnabled
                          ? 'Activo · Cada ${_formatIntervalLabel(_beepIntervalSec)}'
                          : 'Desactivado',
                      style: TextStyle(
                        color: _beepEnabled
                            ? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7))
                            : const Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: _beepEnabled ? FontWeight.w600 : FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Switch(
                value: _beepEnabled,
                activeThumbColor: Colors.white,
                activeTrackColor: const Color(0xFF0284C7),
                inactiveThumbColor: isDark ? const Color(0xFF94A3B8) : Colors.white,
                inactiveTrackColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (enabled) {
                  setState(() {
                    _beepEnabled = enabled;
                    if (enabled && _beepIntervalSec <= 0) {
                      _beepIntervalSec = 60;
                    }
                    if (enabled) {
                      _lastBeepIntervalIndex = _elapsed.inSeconds ~/ _beepIntervalSec;
                    }
                  });
                  StorageService().setStopwatchBeepEnabled(enabled);
                  if (enabled) {
                    StorageService().setStopwatchBeepInterval(_beepIntervalSec);
                    AudioService().playBeepShort();
                  }
                },
              ),
            ],
          ),
          if (_beepEnabled) ...[
            const SizedBox(height: 8),
            // Fila de frecuencias predefinidas (sin scroll horizontal)
            Row(
              children: [
                Expanded(
                  child: _buildIntervalOption('30s', 30, isSelected: _beepIntervalSec == 30, isDark: isDark),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildIntervalOption('1 min', 60, isSelected: _beepIntervalSec == 60, isDark: isDark),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildIntervalOption('2 min', 120, isSelected: _beepIntervalSec == 120, isDark: isDark),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildIntervalOption('5 min', 300, isSelected: _beepIntervalSec == 300, isDark: isDark),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Botón Personalizado siempre visible, sin necesidad de scrollear
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _showCustomIntervalDialog,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: isCustomActive
                        ? const Color(0xFF0284C7)
                        : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isCustomActive
                          ? const Color(0xFF38BDF8)
                          : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 15,
                        color: isCustomActive
                            ? Colors.white
                            : (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7)),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          isCustomActive
                              ? 'Personalizado: ${_formatIntervalLabel(_beepIntervalSec)}'
                              : 'Personalizado',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isCustomActive
                                ? Colors.white
                                : (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7)),
                            fontSize: 12,
                            fontWeight: isCustomActive ? FontWeight.bold : FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: isCustomActive
                            ? Colors.white70
                            : (isDark ? const Color(0xFF64748B) : const Color(0xFF0284C7)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIntervalOption(String label, int val, {required bool isSelected, required bool isDark}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _beepEnabled = true;
            _beepIntervalSec = val;
            _lastBeepIntervalIndex = _elapsed.inSeconds ~/ val;
          });
          StorageService().setStopwatchBeepEnabled(true);
          StorageService().setStopwatchBeepInterval(val);
          AudioService().playBeepShort();
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF0284C7)
                : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF38BDF8)
                  : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
            ),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCustomIntervalDialog() {
    int mins = _customIntervalSec ~/ 60;
    int secs = _customIntervalSec % 60;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1E293B),
            title: const Row(
              children: [
                Icon(Icons.tune_rounded, color: Color(0xFF38BDF8), size: 22),
                SizedBox(width: 8),
                Text(
                  'Aviso Personalizado',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Elegí cada cuánto tiempo querés el bip para controlar tu ritmo y referencias:',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Minutos
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => mins = (mins + 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            child: Icon(Icons.arrow_drop_up, color: Color(0xFF38BDF8), size: 28),
                          ),
                        ),
                        Container(
                          width: 56,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF334155)),
                          ),
                          child: Text(
                            mins.toString().padLeft(2, '0'),
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => mins = (mins - 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            child: Icon(Icons.arrow_drop_down, color: Color(0xFF38BDF8), size: 28),
                          ),
                        ),
                        const Text('MINUTOS', style: TextStyle(color: Color(0xFF64748B), fontSize: 9.5, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 10, right: 10, bottom: 14),
                      child: Text(':', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 24, fontWeight: FontWeight.bold)),
                    ),
                    // Segundos
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => secs = (secs + 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            child: Icon(Icons.arrow_drop_up, color: Color(0xFF38BDF8), size: 28),
                          ),
                        ),
                        Container(
                          width: 56,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF334155)),
                          ),
                          child: Text(
                            secs.toString().padLeft(2, '0'),
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => secs = (secs - 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            child: Icon(Icons.arrow_drop_down, color: Color(0xFF38BDF8), size: 28),
                          ),
                        ),
                        const Text('SEGUNDOS', style: TextStyle(color: Color(0xFF64748B), fontSize: 9.5, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Presets rápidos
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildQuickPreset('15s', () => setDlgState(() { mins = 0; secs = 15; })),
                    _buildQuickPreset('30s', () => setDlgState(() { mins = 0; secs = 30; })),
                    _buildQuickPreset('45s', () => setDlgState(() { mins = 0; secs = 45; })),
                    _buildQuickPreset('1m 15s', () => setDlgState(() { mins = 1; secs = 15; })),
                    _buildQuickPreset('1m 30s', () => setDlgState(() { mins = 1; secs = 30; })),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar', style: TextStyle(color: Color(0xFF94A3B8))),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  final calculated = (mins * 60) + secs;
                  if (calculated > 0) {
                    setState(() {
                      _beepEnabled = true;
                      _customIntervalSec = calculated;
                      _beepIntervalSec = calculated;
                      _lastBeepIntervalIndex = _elapsed.inSeconds ~/ calculated;
                    });
                    StorageService().setStopwatchBeepEnabled(true);
                    StorageService().setCustomBeepInterval(calculated);
                    StorageService().setStopwatchBeepInterval(calculated);
                    AudioService().playBeepShort();
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('Guardar y Aplicar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildQuickPreset(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String _formatIntervalLabel(int sec) {
    if (sec <= 0) return 'Sin bip';
    if (sec < 60) return '$sec seg';
    final m = sec ~/ 60;
    final s = sec % 60;
    if (s == 0) return '$m min';
    return '${m}m ${s}s';
  }

  Widget _buildControlButtons({required bool isRunning, required bool isPaused, required bool isDark}) {
    return Row(
      children: [
        // Botón REINICIAR (Reset)
        Expanded(
          flex: 1,
          child: _buildActionButton(
            onPressed: (_elapsed > Duration.zero) ? _reset : null,
            icon: Icons.refresh,
            label: 'Reinicio',
            bg: const Color(0xFF334155),
            fg: Colors.white,
            isDark: isDark,
          ),
        ),

        const SizedBox(width: 8),

        // Botón VUELTA (Lap)
        Expanded(
          flex: 1,
          child: _buildActionButton(
            onPressed: isRunning ? _addLap : null,
            icon: Icons.flag_outlined,
            label: 'Vuelta',
            bg: isDark ? const Color(0xFF1E3A8A) : const Color(0xFF0284C7),
            fg: isDark ? const Color(0xFFBFDBFE) : Colors.white,
            isDark: isDark,
          ),
        ),

        const SizedBox(width: 8),

        // Botón INICIAR / PAUSAR / CONTINUAR
        Expanded(
          flex: 1,
          child: _buildActionButton(
            onPressed: isRunning ? _pause : _start,
            icon: isRunning
                ? Icons.pause_rounded
                : (isPaused ? Icons.play_arrow_rounded : Icons.play_arrow_rounded),
            label: isRunning
                ? 'Pausar'
                : (isPaused ? 'Continuar' : 'Iniciar'),
            bg: isRunning
                ? const Color(0xFFE11D48)
                : (isPaused ? const Color(0xFFF59E0B) : const Color(0xFF059669)),
            fg: Colors.white,
            isPrimary: true,
            isDark: isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
    required bool isDark,
    bool isPrimary = false,
  }) {
    final isDisabled = onPressed == null;
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        disabledForegroundColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        elevation: isPrimary ? 3 : (isDisabled ? 0 : 1),
        side: isDisabled
            ? BorderSide(color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
            : BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: isPrimary ? 20 : 18),
            const SizedBox(width: 4),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: isPrimary ? 14 : 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
