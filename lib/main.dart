import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game/blokito_game.dart';
import 'overlays/game_over_overlay.dart';
import 'widgets/touch_controls.dart';

void main() {
  runApp(const BlokitoApp());
}

class BlokitoApp extends StatelessWidget {
  const BlokitoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Blokito',
      debugShowCheckedModeBanner: false,
      home: GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final BlokitoGame game = BlokitoGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _GameStack(game: game)),
            TouchControls(game: game),
          ],
        ),
      ),
    );
  }
}

/// Empilha o GameWidget e a logo PNG posicionada por cima.
class _GameStack extends StatefulWidget {
  final BlokitoGame game;
  const _GameStack({required this.game});

  @override
  State<_GameStack> createState() => _GameStackState();
}

class _GameStackState extends State<_GameStack> {
  late VoidCallback _layoutListener;
  Rect _logoRect = Rect.zero;

  @override
  void initState() {
    super.initState();
    _layoutListener = _onLayoutChanged;
    widget.game.addLayoutListener(_layoutListener);
  }

  void _onLayoutChanged() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final newRect = widget.game.logoRect;
      if (newRect != _logoRect) {
        setState(() => _logoRect = newRect);
      }
    });
  }

  @override
  void dispose() {
    widget.game.removeLayoutListener(_layoutListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Padding interno do painel de logo: dá um respiro entre a borda do painel e a imagem.
    final padding =
        (_logoRect.shortestSide * 0.12).clamp(4.0, 14.0);

    return Stack(
      children: [
        // Camada 1: o jogo (desenha o fundo do painel de logo no canvas).
        Positioned.fill(
          child: GameWidget(
            game: widget.game,
            overlayBuilderMap: {
              'GameOver': (context, game) => GameOverOverlay(
                    game: game as BlokitoGame,
                  ),
            },
            autofocus: true,
          ),
        ),
        // Camada 2: logo PNG sobreposta no retângulo calculado pelo jogo.
        if (_logoRect.width > 0 && _logoRect.height > 0)
          Positioned(
            left: _logoRect.left + padding,
            top: _logoRect.top + padding,
            width: _logoRect.width - (padding * 2),
            height: _logoRect.height - (padding * 2),
            child: IgnorePointer(
              child: Image.asset(
                'assets/blokito_logo.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
      ],
    );
  }
}
