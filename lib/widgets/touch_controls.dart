import 'package:flutter/material.dart';
import '../game/blokito_game.dart';

/// Controles touch para celular.
///
/// O tamanho dos botões adapta com base no tamanho da tela:
/// telas estreitas (celular em pé) ganham botões maiores e mais "ergonômicos",
/// telas largas (desktop/tablet) usam botões menores e mais discretos.
///
/// - Linha superior: HOLD, GIRAR, DROP (ações de toque único)
/// - Linha inferior: ←, ↓, →
class TouchControls extends StatelessWidget {
  final BlokitoGame game;
  const TouchControls({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final mediaWidth = MediaQuery.of(context).size.width;

    // Tamanho dos botões proporcional à largura da tela.
    // No mínimo 64px (mesmo em telas muito estreitas), no máximo 110px.
    final buttonWidth = (mediaWidth * 0.22).clamp(64.0, 110.0);
    final buttonHeight = (buttonWidth * 0.7).clamp(48.0, 78.0);
    final iconSize = (buttonWidth * 0.28).clamp(18.0, 32.0);
    final labelSize = (buttonWidth * 0.13).clamp(9.0, 14.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0A0E27),
        border: Border(top: BorderSide(color: Color(0xFF4A5FD0), width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Linha superior
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _TapButton(
                  icon: Icons.swap_horiz,
                  label: 'HOLD',
                  width: buttonWidth,
                  height: buttonHeight,
                  iconSize: iconSize,
                  labelSize: labelSize,
                  onTap: game.hold,
                ),
                const SizedBox(width: 20),
                _TapButton(
                  icon: Icons.rotate_right,
                  label: 'GIRAR',
                  width: buttonWidth,
                  height: buttonHeight,
                  iconSize: iconSize,
                  labelSize: labelSize,
                  onTap: game.rotate,
                ),
                const SizedBox(width: 20),
                _TapButton(
                  icon: Icons.vertical_align_bottom,
                  label: 'DROP',
                  width: buttonWidth,
                  height: buttonHeight,
                  iconSize: iconSize,
                  labelSize: labelSize,
                  onTap: game.hardDrop,
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Linha inferior
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _HoldButton(
                  icon: Icons.arrow_left,
                  label: '←',
                  width: buttonWidth,
                  height: buttonHeight,
                  iconSize: iconSize,
                  labelSize: labelSize,
                  onStart: game.startHoldLeft,
                  onStop: game.stopHoldLeft,
                ),
                const SizedBox(width: 20),
                _HoldButton(
                  icon: Icons.arrow_drop_down,
                  label: '↓',
                  width: buttonWidth,
                  height: buttonHeight,
                  iconSize: iconSize,
                  labelSize: labelSize,
                  onStart: game.startHoldDown,
                  onStop: game.stopHoldDown,
                ),
                const SizedBox(width: 20),
                _HoldButton(
                  icon: Icons.arrow_right,
                  label: '→',
                  width: buttonWidth,
                  height: buttonHeight,
                  iconSize: iconSize,
                  labelSize: labelSize,
                  onStart: game.startHoldRight,
                  onStop: game.stopHoldRight,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Botão que dispara onStart ao pressionar e onStop ao soltar.
/// Usado para movimentos que devem se repetir enquanto segurados.
class _HoldButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final double width;
  final double height;
  final double iconSize;
  final double labelSize;
  final VoidCallback onStart;
  final VoidCallback onStop;

  const _HoldButton({
    required this.icon,
    required this.label,
    required this.width,
    required this.height,
    required this.iconSize,
    required this.labelSize,
    required this.onStart,
    required this.onStop,
  });

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  bool _pressed = false;

  void _start() {
    if (_pressed) return;
    setState(() => _pressed = true);
    widget.onStart();
  }

  void _stop() {
    if (!_pressed) return;
    setState(() => _pressed = false);
    widget.onStop();
  }

  @override
  void dispose() {
    if (_pressed) widget.onStop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _start(),
      onPointerUp: (_) => _stop(),
      onPointerCancel: (_) => _stop(),
      child: _buttonVisual(
        icon: widget.icon,
        label: widget.label,
        pressed: _pressed,
        width: widget.width,
        height: widget.height,
        iconSize: widget.iconSize,
        labelSize: widget.labelSize,
      ),
    );
  }
}

/// Botão de toque único (sem repetição).
class _TapButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final double width;
  final double height;
  final double iconSize;
  final double labelSize;
  final VoidCallback onTap;

  const _TapButton({
    required this.icon,
    required this.label,
    required this.width,
    required this.height,
    required this.iconSize,
    required this.labelSize,
    required this.onTap,
  });

  @override
  State<_TapButton> createState() => _TapButtonState();
}

class _TapButtonState extends State<_TapButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        setState(() => _pressed = true);
        widget.onTap();
      },
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: _buttonVisual(
        icon: widget.icon,
        label: widget.label,
        pressed: _pressed,
        width: widget.width,
        height: widget.height,
        iconSize: widget.iconSize,
        labelSize: widget.labelSize,
      ),
    );
  }
}

/// Aparência visual compartilhada dos botões.
Widget _buttonVisual({
  required IconData icon,
  required String label,
  required bool pressed,
  required double width,
  required double height,
  required double iconSize,
  required double labelSize,
}) {
  return AnimatedContainer(
    duration: const Duration(milliseconds: 80),
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: pressed ? const Color(0xFF2C3E80) : const Color(0xFF1A1F3A),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: pressed ? const Color(0xFF00E5FF) : const Color(0xFF4A5FD0),
        width: pressed ? 2 : 1.5,
      ),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: const Color(0xFF00E5FF), size: iconSize),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: labelSize,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
      ],
    ),
  );
}
