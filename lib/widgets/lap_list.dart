import 'package:flutter/material.dart';
import '../models/lap_item.dart';

class LapList extends StatelessWidget {
  final List<LapItem> laps;
  final VoidCallback onClear;
  final int targetIntervalSec;

  const LapList({
    super.key,
    required this.laps,
    required this.onClear,
    this.targetIntervalSec = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (laps.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.timer_outlined,
              size: 48,
              color: isDark ? Colors.white.withAlpha(51) : Colors.black26,
            ),
            const SizedBox(height: 12),
            Text(
              'No hay vueltas registradas',
              style: TextStyle(
                color: isDark ? Colors.white.withAlpha(102) : const Color(0xFF64748B),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pulsa "Vuelta" mientras corre para marcar segmentos',
              style: TextStyle(
                color: isDark ? Colors.white.withAlpha(64) : Colors.black38,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    // Calcular la vuelta más rápida y más lenta para comparar
    LapItem? fastestLap;
    LapItem? slowestLap;

    if (laps.length >= 2) {
      fastestLap = laps.reduce((a, b) => a.lapTime < b.lapTime ? a : b);
      slowestLap = laps.reduce((a, b) => a.lapTime > b.lapTime ? a : b);
    }

    final headerBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
    final defaultTextColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final rowBorder = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final headerTextColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);

    return Column(
      children: [
        // Encabezado de la lista
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'VUELTAS (${laps.length})',
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.delete_sweep_outlined, size: 16, color: Color(0xFFEF4444)),
                label: const Text(
                  'Limpiar',
                  style: TextStyle(color: Color(0xFFEF4444), fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        // Fila de títulos de columnas con contraste deportivo de alta legibilidad
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: headerBg,
            border: Border(
              top: BorderSide(color: borderColor, width: 1),
              bottom: BorderSide(color: borderColor, width: 1),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 70,
                child: Text(
                  '# VUELTA',
                  style: TextStyle(
                    color: headerTextColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'TIEMPO VUELTA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: headerTextColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'TIEMPO TOTAL',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: headerTextColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Lista invertida (la más reciente arriba)
        Expanded(
          child: ListView.builder(
            itemCount: laps.length,
            itemBuilder: (context, index) {
              final lap = laps[laps.length - 1 - index];
              final isFastest = fastestLap != null && lap.number == fastestLap.number;
              final isSlowest = slowestLap != null && lap.number == slowestLap.number;

              Color rowColor = Colors.transparent;
              Color highlightColor = defaultTextColor;
              String? badgeText;

              if (isFastest) {
                rowColor = const Color(0xFF10B981).withAlpha(isDark ? 31 : 25);
                highlightColor = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
                badgeText = 'RÁPIDA';
              } else if (isSlowest) {
                rowColor = const Color(0xFFEF4444).withAlpha(isDark ? 31 : 25);
                highlightColor = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
                badgeText = 'LENTA';
              }

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: rowColor,
                  border: Border(
                    bottom: BorderSide(color: rowBorder, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Row(
                        children: [
                          Text(
                            '#${lap.number.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              color: highlightColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          if (badgeText != null) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: isFastest ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                badgeText[0],
                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            lap.formattedLapTime,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              color: highlightColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (targetIntervalSec > 0) ...[
                            const SizedBox(height: 2),
                            Builder(
                              builder: (context) {
                                final diffMs = lap.lapTime.inMilliseconds - (targetIntervalSec * 1000);
                                final diffSec = diffMs / 1000.0;
                                final isBetter = diffSec < 0;
                                final isWorse = diffSec > 0;
                                final sign = diffSec > 0 ? '+' : '';
                                final diffText = '$sign${diffSec.toStringAsFixed(1)}s ${isBetter ? '▲ Mejoró' : (isWorse ? '▼ Superó' : '= Exacto')}';
                                final diffColor = isBetter ? const Color(0xFF059669) : (isWorse ? const Color(0xFFDC2626) : headerTextColor);
                                return Text(
                                  diffText,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: diffColor,
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: Text(
                        lap.formattedTotalTime,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
