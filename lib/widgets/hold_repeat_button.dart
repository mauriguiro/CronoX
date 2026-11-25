import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Botón con autorepetición al mantener presionado.
/// Al tocar una vez se dispara inmediatamente.
/// Al mantener presionado más de 350ms, se repite periódicamente a un ritmo moderado
/// con respuesta háptica táctil en cada incremento (sensor de cambio de número).
class HoldRepeatButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTrigger;
  final Duration initialDelay;
  final Duration repeatInterval;

  const HoldRepeatButton({
    super.key,
    required this.child,
    required this.onTrigger,
    this.initialDelay = const Duration(milliseconds: 350),
    this.repeatInterval = const Duration(milliseconds: 90),
  });

  @override
  State<HoldRepeatButton> createState() => _HoldRepeatButtonState();
}

class _HoldRepeatButtonState extends State<HoldRepeatButton> {
  Timer? _initialTimer;
  Timer? _periodicTimer;

  void _start() {
    widget.onTrigger();
    HapticFeedback.selectionClick();

    _initialTimer = Timer(widget.initialDelay, () {
      _periodicTimer = Timer.periodic(widget.repeatInterval, (_) {
        widget.onTrigger();
        HapticFeedback.selectionClick();
      });
    });
  }

  void _stop() {
    _initialTimer?.cancel();
    _periodicTimer?.cancel();
    _initialTimer = null;
    _periodicTimer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _start(),
      onTapUp: (_) => _stop(),
      onTapCancel: () => _stop(),
      child: widget.child,
    );
  }
}
