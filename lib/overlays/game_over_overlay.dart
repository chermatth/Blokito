import 'package:flutter/material.dart';
import '../game/blokito_game.dart';

/// Overlay de Game Over
/// adaptado para mostrar a logo, estatísticas finais e botão de reiniciar.
class GameOverOverlay extends StatelessWidget {
  final BlokitoGame game;
  const GameOverOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.75),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1F3A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF00E5FF), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo do jogo no topo do diálogo.
              Image.asset(
                'assets/blokito_logo.png',
                height: 56,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
              const SizedBox(height: 12),
              const Text(
                'GAME OVER',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 20),
              _statRow('Pontuação', '${game.score}'),
              const SizedBox(height: 8),
              _statRow('Nível alcançado', '${game.level}'),
              const SizedBox(height: 8),
              _statRow('Linhas removidas', '${game.linesCleared}'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: game.restart,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E5FF),
                  foregroundColor: Colors.black,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                child: const Text('REINICIAR'),
              ),
              const SizedBox(height: 8),
              const Text(
                'ou pressione R',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 14)),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
      ],
    );
  }
}
