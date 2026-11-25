import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../main.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import 'stopwatch_tab.dart';
import 'countdown_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _keepScreenOn = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadWakelockState();
  }

  Future<void> _loadWakelockState() async {
    final storage = StorageService();
    await storage.init();
    final saved = storage.getKeepScreenOn();
    final savedSound = storage.getSoundType();
    AudioService().setSoundType(savedSound);

    if (mounted) {
      setState(() => _keepScreenOn = saved);
      if (saved) {
        WakelockPlus.enable();
      }
    }
  }

  void _showSoundSettingsDialog() {
    int selectedSound = AudioService().soundType;
    double currentVolume = AudioService().volume;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1E293B),
            title: const Row(
              children: [
                Icon(Icons.surround_sound_rounded, color: Color(0xFF00E5FF), size: 24),
                SizedBox(width: 8),
                Text(
                  'Configurar Sonido',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Elegí el tono para los bips periódicos y referencias:',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  ...AudioService.availableSounds.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final isSelected = selectedSound == idx;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF0284C7).withAlpha(51) : const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF38BDF8) : const Color(0xFF334155),
                          width: 1.5,
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        title: Text(
                          item['name']!,
                          style: TextStyle(
                            color: isSelected ? const Color(0xFF38BDF8) : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          item['desc']!,
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF38BDF8), size: 28),
                          tooltip: 'Escuchar prueba',
                          onPressed: () {
                            AudioService().playPreview(idx);
                          },
                        ),
                        onTap: () {
                          setDialogState(() {
                            selectedSound = idx;
                          });
                          AudioService().setSoundType(idx);
                          AudioService().playPreview(idx);
                          StorageService().setSoundType(idx);
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                  const Divider(color: Color(0xFF334155)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.volume_up, size: 18, color: Color(0xFF94A3B8)),
                      const SizedBox(width: 8),
                      const Text(
                        'Volumen',
                        style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      Expanded(
                        child: Slider(
                          value: currentVolume,
                          min: 0.0,
                          max: 1.0,
                          activeColor: const Color(0xFF00E5FF),
                          inactiveColor: const Color(0xFF334155),
                          onChanged: (val) {
                            setDialogState(() => currentVolume = val);
                            AudioService().setVolume(val);
                          },
                          onChangeEnd: (val) {
                            AudioService().playPreview(selectedSound);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Listo'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _toggleKeepScreenOn() {
    setState(() {
      _keepScreenOn = !_keepScreenOn;
    });
    StorageService().setKeepScreenOn(_keepScreenOn);
    if (_keepScreenOn) {
      WakelockPlus.enable();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pantalla siempre encendida activada'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      WakelockPlus.disable();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pantalla en modo normal (puede apagarse mientras corre el audio de fondo)'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF00E5FF).withAlpha(51),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFF00E5FF)),
              ),
              child: const Text(
                'CronoX',
                style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'v1.1',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'App de cronometraje deportivo y temporizador de alta precisión.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            SizedBox(height: 12),
            Text(
              '• Segundo Plano y Bloqueo:',
              style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              'Funciona con la pantalla bloqueada o en el bolsillo emitiendo alertas sonoras.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            SizedBox(height: 8),
            Text(
              '• Cronómetro:',
              style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              'Bip periódico por frecuencia (1m, 5m, etc.) y comparativa de vueltas.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            SizedBox(height: 8),
            Text(
              '• Cuenta Regresiva:',
              style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Text(
              'Alerta de proximidad 5..4..3..2 y bip largo en 0, con opción de reinicio automático.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendido', style: TextStyle(color: Color(0xFF38BDF8))),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _toggleTheme() {
    final newMode = themeNotifier.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    themeNotifier.value = newMode;
    StorageService().setIsDarkMode(newMode == ThemeMode.dark);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF090D16) : const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer_rounded,
              color: isDark ? const Color(0xFF00E5FF) : const Color(0xFF0284C7),
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              'CronoX',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontWeight: FontWeight.w900,
                fontSize: 19,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: (isDark ? const Color(0xFF00E5FF) : const Color(0xFF0284C7)).withAlpha(38),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: (isDark ? const Color(0xFF00E5FF) : const Color(0xFF0284C7)).withAlpha(128),
                ),
              ),
              child: Text(
                'v1.1',
                style: TextStyle(
                  color: isDark ? const Color(0xFF00E5FF) : const Color(0xFF0284C7),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // Botón cambio de tema Modo Claro / Oscuro
          IconButton(
            tooltip: isDark ? 'Cambiar a Modo Claro' : 'Cambiar a Modo Oscuro',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDark ? const Color(0xFFFACC15) : const Color(0xFF4F46E5),
              size: 22,
            ),
            onPressed: _toggleTheme,
          ),
          // Botón configuración de sonido
          IconButton(
            tooltip: 'Configurar sonido de alertas',
            icon: Icon(
              Icons.volume_up_rounded,
              color: isDark ? const Color(0xFF00E5FF) : const Color(0xFF0284C7),
              size: 22,
            ),
            onPressed: _showSoundSettingsDialog,
          ),
          // Botón mantener pantalla encendida
          IconButton(
            tooltip: _keepScreenOn ? 'Pantalla siempre activa (ON)' : 'Pantalla normal (OFF)',
            icon: Icon(
              _keepScreenOn ? Icons.wb_sunny_rounded : Icons.wb_sunny_outlined,
              color: _keepScreenOn ? const Color(0xFFF59E0B) : const Color(0xFF64748B),
              size: 22,
            ),
            onPressed: _toggleKeepScreenOn,
          ),
          // Botón información
          IconButton(
            tooltip: 'Información',
            icon: const Icon(Icons.info_outline, color: Color(0xFF94A3B8), size: 22),
            onPressed: _showInfoDialog,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Pestañas (Selector completamente separado del AppBar, sin solapamiento)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: const Color(0xFF0284C7),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: const [
                Tab(
                  icon: Icon(Icons.timer_outlined, size: 18),
                  text: 'Cronómetro',
                  iconMargin: EdgeInsets.only(bottom: 2),
                ),
                Tab(
                  icon: Icon(Icons.hourglass_bottom_rounded, size: 18),
                  text: 'Cuenta Regresiva',
                  iconMargin: EdgeInsets.only(bottom: 2),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                StopwatchTab(),
                CountdownTab(),
              ],
            ),
          ),
          // Firma obligatoria al final de la app solicitada por el usuario
          _buildFooter(isDark),
        ],
      ),
    );
  }

  Widget _buildFooter(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF8FAFC),
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Text(
          'By CAELUM. Bussines group. Software / Labs',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
            fontSize: 10,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
