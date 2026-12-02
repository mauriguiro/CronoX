import 'package:flutter/material.dart';

class DigitalDisplay extends StatelessWidget {
  final Duration duration;
  final bool showMilliseconds;
  final Color primaryColor;
  final Color accentColor;

  const DigitalDisplay({
    super.key,
    required this.duration,
    this.showMilliseconds = true,
    this.primaryColor = const Color(0xFF00E5FF), // Cyan deportivo
    this.accentColor = const Color(0xFF76FF03),  // Verde neón
  });

  @override
  Widget build(BuildContext context) {
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    final centiseconds = (duration.inMilliseconds.remainder(1000) / 10).floor();

    final daysStr = days.toString().padLeft(2, '0');
    final hoursStr = hours.toString().padLeft(2, '0');
    final minutesStr = minutes.toString().padLeft(2, '0');
    final secondsStr = seconds.toString().padLeft(2, '0');
    final centisStr = centiseconds.toString().padLeft(2, '0');

    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 380;

    final mainSize = days > 0
        ? (isCompact ? 32.0 : 38.0)
        : (isCompact ? 40.0 : 48.0);
    final secSize = days > 0
        ? (isCompact ? 28.0 : 32.0)
        : (isCompact ? 32.0 : 38.0);
    final centiSize = isCompact ? 20.0 : 24.0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final digitsPrimaryColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final effectivePrimary = !isDark && primaryColor == const Color(0xFF00E5FF)
        ? const Color(0xFF0284C7)
        : primaryColor;
    final effectiveAccent = !isDark && accentColor == const Color(0xFF76FF03)
        ? const Color(0xFF16A34A)
        : accentColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: effectivePrimary.withAlpha(isDark ? 76 : 120), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: effectivePrimary.withAlpha(isDark ? 30 : 25),
            blurRadius: 18,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (days > 0) ...[
              // DÍAS (cuando el tiempo es >= 24h)
              _buildUnitBlock(
                digits: daysStr,
                label: 'DÍAS',
                fontSize: mainSize,
                color: isDark ? const Color(0xFFFACC15) : const Color(0xFFD97706),
                isBold: true,
              ),
              _buildSeparator('d', fontSize: mainSize - 8, color: isDark ? const Color(0xFFFACC15) : const Color(0xFFD97706)),
            ],
            // HORAS
            _buildUnitBlock(
              digits: hoursStr,
              label: 'HOR',
              fontSize: mainSize,
              color: digitsPrimaryColor,
              isBold: true,
            ),
            _buildSeparator(':', fontSize: mainSize - 6, color: effectivePrimary),
            // MINUTOS
            _buildUnitBlock(
              digits: minutesStr,
              label: 'MIN',
              fontSize: mainSize,
              color: digitsPrimaryColor,
              isBold: true,
            ),
            _buildSeparator(':', fontSize: mainSize - 6, color: effectivePrimary),
            // SEGUNDOS
            _buildUnitBlock(
              digits: secondsStr,
              label: 'SEG',
              fontSize: secSize,
              color: effectivePrimary,
              isBold: true,
            ),
            if (showMilliseconds) ...[
              _buildSeparator('.', fontSize: centiSize + 4, color: effectiveAccent.withAlpha(204)),
              // MILISEGUNDOS / CENTÉSIMAS
              _buildUnitBlock(
                digits: centisStr,
                label: 'MS',
                fontSize: centiSize,
                color: effectiveAccent,
                isBold: false,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUnitBlock({
    required String digits,
    required String label,
    required double fontSize,
    required Color color,
    required bool isBold,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          digits,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            letterSpacing: 1.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildSeparator(String char, {required double fontSize, required Color color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            char,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: color.withAlpha(230),
            ),
          ),
          const SizedBox(height: 14), // Espacio compensador para alinear con la fila de etiquetas
        ],
      ),
    );
  }
}
