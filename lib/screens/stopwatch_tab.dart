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
      setState(() {
        _beepIntervalSec = storage.getStopwatchBeepInterval();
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
      title: 'CronoX v1.1 - Cronómetro',
      text: 'Corriendo: ${LapItem.formatDuration(_stopwatch.elapsed, showMilliseconds: false)}',
    );

    // Temporizador a 33ms (~30 FPS) para actualización suave y precisa de centésimas
    _timer = Timer.periodic(const Duration(milliseconds: 33), (timer) {
      if (!mounted) return;
      final currentElapsed = _stopwatch.elapsed;

      // Comprobar aviso de frecuencia sonora
      if (_beepIntervalSec > 0) {
        final currentIntervalIndex = currentElapsed.inSeconds ~/ _beepIntervalSec;
        if (currentIntervalIndex > _lastBeepIntervalIndex && currentIntervalIndex > 0) {
          _lastBeepIntervalIndex = currentIntervalIndex;
          AudioService().playBeepShort();
        }
      }

      // Actualizar notificación en segundo plano cada segundo
      if (timer.tick % 30 == 0) {
        BackgroundService().updateNotification(
          title: 'CronoX v1.1 - Cronómetro',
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
      title: 'CronoX v1.1 - Pausado',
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
              _buildControlButtons(isRunning: isRunning, isPaused: isPaused),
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
              targetIntervalSec: _beepIntervalSec,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFrequencySelector(bool isDark) {
    final standardVals = [0, 30, 60, 120, 300, 600];
    final isCustomActive = _beepIntervalSec > 0 && !standardVals.contains(_beepIntervalSec);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_outlined, size: 16, color: Color(0xFF38BDF8)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Aviso sonoro periódico',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_beepIntervalSec > 0)
                GestureDetector(
                  onTap: _showCustomIntervalDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withAlpha(isDark ? 51 : 30),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF0284C7)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Cada ${_formatIntervalLabel(_beepIntervalSec)}',
                          style: const TextStyle(color: Color(0xFF0284C7), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.edit_outlined, size: 12, color: Color(0xFF0284C7)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildIntervalChip('Sin bip', 0, isSelected: _beepIntervalSec == 0, isDark: isDark),
                _buildIntervalChip('30s', 30, isSelected: _beepIntervalSec == 30, isDark: isDark),
                _buildIntervalChip('1 min', 60, isSelected: _beepIntervalSec == 60, isDark: isDark),
                _buildIntervalChip('2 min', 120, isSelected: _beepIntervalSec == 120, isDark: isDark),
                _buildIntervalChip('5 min', 300, isSelected: _beepIntervalSec == 300, isDark: isDark),
                // Opción Personalizado
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: Icon(
                      Icons.tune_rounded,
                      size: 14,
                      color: isCustomActive ? Colors.white : const Color(0xFF0284C7),
                    ),
                    label: Text(
                      isCustomActive
                          ? 'Personalizado: ${_formatIntervalLabel(_customIntervalSec)}'
                          : 'Personalizado...',
                    ),
                    backgroundColor: isCustomActive ? const Color(0xFF0284C7) : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
                    labelStyle: TextStyle(
                      color: isCustomActive ? Colors.white : (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7)),
                      fontSize: 12,
                      fontWeight: isCustomActive ? FontWeight.bold : FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: isCustomActive ? const Color(0xFF38BDF8) : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                      ),
                    ),
                    onPressed: () {
                      _showCustomIntervalDialog();
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntervalChip(String label, int val, {required bool isSelected, required bool isDark}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: const Color(0xFF0284C7),
        backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected ? const Color(0xFF38BDF8) : const Color(0xFF334155),
          ),
        ),
        onSelected: (selected) {
          if (selected) {
            setState(() {
              _beepIntervalSec = val;
              _lastBeepIntervalIndex = _elapsed.inSeconds ~/ (val > 0 ? val : 1);
            });
            StorageService().setStopwatchBeepInterval(val);
            if (val > 0) AudioService().playBeepShort();
          }
        },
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
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Minutos
                    Column(
                      children: [
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => mins = (mins + 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Icon(Icons.arrow_drop_up, color: Color(0xFF38BDF8), size: 32),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF334155)),
                          ),
                          child: Text(
                            mins.toString().padLeft(2, '0'),
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => mins = (mins - 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Icon(Icons.arrow_drop_down, color: Color(0xFF38BDF8), size: 32),
                          ),
                        ),
                        const Text('MINUTOS', style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(':', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 28, fontWeight: FontWeight.bold)),
                    ),
                    // Segundos
                    Column(
                      children: [
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => secs = (secs + 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Icon(Icons.arrow_drop_up, color: Color(0xFF38BDF8), size: 32),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF334155)),
                          ),
                          child: Text(
                            secs.toString().padLeft(2, '0'),
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        HoldRepeatButton(
                          onTrigger: () => setDlgState(() => secs = (secs - 1).clamp(0, 59)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Icon(Icons.arrow_drop_down, color: Color(0xFF38BDF8), size: 32),
                          ),
                        ),
                        const Text('SEGUNDOS', style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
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
                      _customIntervalSec = calculated;
                      _beepIntervalSec = calculated;
                      _lastBeepIntervalIndex = _elapsed.inSeconds ~/ calculated;
                    });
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

  Widget _buildControlButtons({required bool isRunning, required bool isPaused}) {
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
            bg: const Color(0xFF1E3A8A),
            fg: const Color(0xFF93C5FD),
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
    bool isPrimary = false,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: const Color(0xFF1E293B).withAlpha(128),
        disabledForegroundColor: const Color(0xFF64748B),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        elevation: isPrimary ? 3 : 1,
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
