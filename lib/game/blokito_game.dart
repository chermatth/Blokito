import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'piece.dart';
import 'playfield.dart';
import 'tetromino.dart';

///
/// Jogo principal do Blokito.
///
class BlokitoGame extends FlameGame with KeyboardEvents {
  // ===== Estado do tabuleiro =====
  final Playfield playfield = Playfield();
  final Random _random = Random();

  Piece? currentPiece;

  // Fila das próximas peças. Sempre mantemos pelo menos 5 nela.
  final List<Tetromino> nextQueue = [];
  static const int nextVisible = 5;

  // Peça em hold (pode ser null). Só pode trocar uma vez por peça ativa.
  Tetromino? heldPiece;
  bool _holdUsedThisTurn = false;

  // Saco atual do sistema 7-bag (vai sendo consumido e re-embaralhado).
  final List<Tetromino> _bag = [];

  // ===== Estado do jogo =====
  int score = 0;
  int linesCleared = 0;
  int level = 1;
  bool gameOver = false;

  // ===== Controle de queda automática =====
  double _fallTimer = 0;
  double get _fallInterval => max(0.08, 0.85 * pow(0.85, level - 1).toDouble());

  // ===== Auto-repeat (DAS - Delayed Auto Shift) =====
  static const double _dasDelay = 0.17;
  static const double _dasInterval = 0.05;

  bool _holdingLeft = false;
  bool _holdingRight = false;
  bool _holdingDown = false;
  double _leftTimer = 0;
  double _rightTimer = 0;
  double _downTimer = 0;
  bool _leftRepeating = false;
  bool _rightRepeating = false;
  bool _downRepeating = false;

  // ===== Layout =====
  // Calculados dinamicamente em _calculateLayout().
  // O jogo tem DOIS layouts diferentes que são escolhidos automaticamente
  // com base na proporção da tela:
  //   - Horizontal (telas largas/quadradas): painéis nas laterais.
  //   - Vertical (celular em pé): painéis em faixas no topo.
  double cellSize = 24;
  Offset boardOffset = Offset.zero;
  double sidePanelWidth = 140;
  bool _isVerticalLayout = false;
  Rect _logoRect = Rect.zero;
  Rect _holdRect = Rect.zero;
  Rect _statsRect = Rect.zero;
  Rect _nextRect = Rect.zero;

  /// Retângulo onde a logo deve ser desenhada. Exposto publicamente para
  /// que o widget Flutter (Image.asset) se posicione exatamente em cima.
  Rect get logoRect => _logoRect;

  /// Indica se o layout atual é vertical (celular em pé). Usado pelo
  /// widget de logo para decidir como se posicionar.
  bool get isVerticalLayout => _isVerticalLayout;

  /// Listeners notificados quando o layout muda (resize). O widget de
  /// logo escuta isso para reposicionar a Image.asset quando necessário.
  final List<VoidCallback> _layoutListeners = [];

  void addLayoutListener(VoidCallback listener) {
    _layoutListeners.add(listener);
  }

  void removeLayoutListener(VoidCallback listener) {
    _layoutListeners.remove(listener);
  }

  void _notifyLayoutListeners() {
    for (final l in _layoutListeners) {
      l();
    }
  }

  @override
  Color backgroundColor() => const Color(0xFF0A0E27);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _calculateLayout();
    _fillNextQueue();
    _spawnNewPiece();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _calculateLayout();
  }

  /// Decide qual layout usar e delega para o método específico.
  /// Regra: se a tela for significativamente mais alta que larga
  /// (proporção > 1.4), usa layout vertical (próprio para celular em pé).
  /// Caso contrário, usa layout horizontal (desktop, tablet, landscape).
  void _calculateLayout() {
    final w = size.x;
    final h = size.y;
    if (w == 0 || h == 0) return;

    _isVerticalLayout = (h / w) > 1.4;
    if (_isVerticalLayout) {
      _calculateVerticalLayout(w, h);
    } else {
      _calculateHorizontalLayout(w, h);
    }
    _notifyLayoutListeners();
  }

  /// Layout HORIZONTAL: para desktop, tablet ou celular em paisagem.
  /// HOLD (sup. esq.) + STATS (inf. esq.) + TABULEIRO (centro) + NEXT (dir).
  void _calculateHorizontalLayout(double w, double h) {
    sidePanelWidth = (w * 0.18).clamp(100.0, 170.0);
    const gap = 16.0;
    const sideMargin = 12.0;
    const verticalMargin = 16.0;

    final availableWidth =
        w - (sidePanelWidth * 2) - (gap * 2) - (sideMargin * 2);
    final availableHeight = h - (verticalMargin * 2);

    final cellByWidth = availableWidth / Playfield.cols;
    final cellByHeight = availableHeight / Playfield.rows;
    cellSize = min(cellByWidth, cellByHeight);

    final boardWidth = cellSize * Playfield.cols;
    final boardHeight = cellSize * Playfield.rows;

    final totalWidth = (sidePanelWidth * 2) + (gap * 2) + boardWidth;
    final startX = (w - totalWidth) / 2;
    final boardY = (h - boardHeight) / 2;
    boardOffset = Offset(startX + sidePanelWidth + gap, boardY);

    // Coluna esquerda dividida em 3 painéis: LOGO, HOLD, STATS.
    // Proporções somam ~92%; resto (8%) é distribuído como gaps entre eles.
    const logoRatio = 0.18;
    const holdRatio = 0.32;
    const statsRatio = 0.42;
    const innerGap = 0.04; // gap entre cada par de painéis
    final logoH = boardHeight * logoRatio;
    final holdH = boardHeight * holdRatio;
    final statsH = boardHeight * statsRatio;
    final innerGapPx = boardHeight * innerGap;

    _logoRect = Rect.fromLTWH(startX, boardY, sidePanelWidth, logoH);
    _holdRect = Rect.fromLTWH(
      startX,
      boardY + logoH + innerGapPx,
      sidePanelWidth,
      holdH,
    );
    _statsRect = Rect.fromLTWH(
      startX,
      boardY + logoH + innerGapPx + holdH + innerGapPx,
      sidePanelWidth,
      statsH,
    );
    _nextRect = Rect.fromLTWH(
      startX + sidePanelWidth + gap + boardWidth + gap,
      boardY,
      sidePanelWidth,
      boardHeight,
    );
  }

  /// Layout VERTICAL: para celular em pé.
  /// Estrutura:
  ///   [LOGO] faixa fina no topo
  ///   [HOLD] + [SCORE/LEVEL/LINES] em uma linha
  ///   [NEXT em faixa horizontal com 5 peças]
  ///   [TABULEIRO grande ocupando quase toda a largura]
  /// O tabuleiro recebe a maior parte da altura disponível.
  void _calculateVerticalLayout(double w, double h) {
    const sideMargin = 12.0;
    const verticalMargin = 12.0;
    const gap = 8.0;

    // Alturas das faixas superiores (proporcionais à altura da tela).
    final logoRowHeight = (h * 0.05).clamp(36.0, 64.0);    // faixa LOGO
    final topRowHeight = (h * 0.08).clamp(70.0, 110.0);    // HOLD + STATS
    final nextRowHeight = (h * 0.09).clamp(70.0, 120.0);   // faixa NEXT

    final availableWidth = w - (sideMargin * 2);
    final availableHeight = h -
        (verticalMargin * 2) -
        logoRowHeight -
        topRowHeight -
        nextRowHeight -
        (gap * 3);

    final cellByWidth = availableWidth / Playfield.cols;
    final cellByHeight = availableHeight / Playfield.rows;
    cellSize = min(cellByWidth, cellByHeight);

    final boardWidth = cellSize * Playfield.cols;

    // Posições Y de cada faixa (em sequência: logo -> top -> next -> board).
    const logoY = verticalMargin;
    final topRowY = logoY + logoRowHeight + gap;
    final nextRowY = topRowY + topRowHeight + gap;
    final boardY = nextRowY + nextRowHeight + gap;

    final boardX = (w - boardWidth) / 2;
    boardOffset = Offset(boardX, boardY);

    final usableWidth = w - (sideMargin * 2);

    // LOGO: faixa fina no topo, ocupando a largura toda.
    _logoRect = Rect.fromLTWH(
      sideMargin, logoY, usableWidth, logoRowHeight,
    );

    // HOLD à esquerda (~35% da largura útil) + STATS ao lado.
    final holdW = usableWidth * 0.35;
    final statsW = usableWidth - holdW - gap;

    _holdRect = Rect.fromLTWH(sideMargin, topRowY, holdW, topRowHeight);
    _statsRect = Rect.fromLTWH(
      sideMargin + holdW + gap,
      topRowY,
      statsW,
      topRowHeight,
    );
    // NEXT: faixa horizontal cobrindo a largura toda.
    _nextRect = Rect.fromLTWH(
      sideMargin,
      nextRowY,
      usableWidth,
      nextRowHeight,
    );
  }

  // ===== SISTEMA 7-BAG =====
  // Gera peças em "sacos" de 7. Cada saco contém as 7 peças clássicas
  // embaralhadas. Quando o saco esvazia, um novo é gerado.
  Tetromino _drawFromBag() {
    if (_bag.isEmpty) {
      _bag.addAll(Tetromino.all);
      _bag.shuffle(_random);
    }
    return _bag.removeAt(0);
  }

  /// Mantém a fila de próximas peças com pelo menos [nextVisible] elementos.
  void _fillNextQueue() {
    while (nextQueue.length < nextVisible) {
      nextQueue.add(_drawFromBag());
    }
  }

  /// Sorteia uma nova peça (da fila) e a posiciona no topo do tabuleiro.
  /// Se ela já não couber, dispara Game Over.
  void _spawnNewPiece() {
    _fillNextQueue();
    final tetromino = nextQueue.removeAt(0);
    _fillNextQueue();
    _placePiece(tetromino);
  }

  /// Cria uma Piece a partir de um Tetromino e a coloca no topo do board.
  /// Se não couber, é Game Over.
  void _placePiece(Tetromino tetromino) {
    final piece = Piece(
      tetromino: tetromino,
      row: -1,
      col: Playfield.cols ~/ 2 - 2,
    );
    if (!playfield.canPlace(piece.currentCells())) {
      _triggerGameOver();
      return;
    }
    currentPiece = piece;
    _holdUsedThisTurn = false;
    _fallTimer = 0;
  }

  void _triggerGameOver() {
    gameOver = true;
    currentPiece = null;
    overlays.add('GameOver');
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameOver || currentPiece == null) return;

    _processAutoRepeat(dt);

    _fallTimer += dt;
    if (_fallTimer >= _fallInterval) {
      _fallTimer = 0;
      _stepDown();
    }
  }

  void _processAutoRepeat(double dt) {
    if (_holdingLeft) {
      _leftTimer += dt;
      final threshold = _leftRepeating ? _dasInterval : _dasDelay;
      if (_leftTimer >= threshold) {
        _leftTimer = 0;
        _leftRepeating = true;
        moveLeft();
      }
    }
    if (_holdingRight) {
      _rightTimer += dt;
      final threshold = _rightRepeating ? _dasInterval : _dasDelay;
      if (_rightTimer >= threshold) {
        _rightTimer = 0;
        _rightRepeating = true;
        moveRight();
      }
    }
    if (_holdingDown) {
      _downTimer += dt;
      final threshold = _downRepeating ? _dasInterval : _dasDelay;
      if (_downTimer >= threshold) {
        _downTimer = 0;
        _downRepeating = true;
        softDrop();
      }
    }
  }

  void _stepDown() {
    final piece = currentPiece;
    if (piece == null) return;

    final newCells = piece.cellsAt(deltaRow: 1);
    if (playfield.canPlace(newCells)) {
      piece.row += 1;
    } else {
      _lockAndSpawn();
    }
  }

  void _lockAndSpawn() {
    final piece = currentPiece;
    if (piece == null) return;

    playfield.lockPiece(piece);
    final cleared = playfield.clearCompleteLines();
    if (cleared > 0) {
      _addScore(cleared);
      linesCleared += cleared;
      level = 1 + linesCleared ~/ 10;
    }
    _spawnNewPiece();
  }

  void _addScore(int lines) {
    const points = {1: 100, 2: 300, 3: 500, 4: 800};
    score += (points[lines] ?? 0) * level;
  }

  // ===== AÇÕES PÚBLICAS =====

  void moveLeft() {
    if (gameOver) return;
    final piece = currentPiece;
    if (piece == null) return;
    final cells = piece.cellsAt(deltaCol: -1);
    if (playfield.canPlace(cells)) piece.col -= 1;
  }

  void moveRight() {
    if (gameOver) return;
    final piece = currentPiece;
    if (piece == null) return;
    final cells = piece.cellsAt(deltaCol: 1);
    if (playfield.canPlace(cells)) piece.col += 1;
  }

  void rotate() {
    if (gameOver) return;
    final piece = currentPiece;
    if (piece == null) return;
    final newRot = piece.nextRotation();
    final cells = piece.cellsAt(rotation: newRot);
    if (playfield.canPlace(cells)) {
      piece.rotationIndex = newRot;
    } else {
      for (final delta in [-1, 1, -2, 2]) {
        final kicked = piece.cellsAt(deltaCol: delta, rotation: newRot);
        if (playfield.canPlace(kicked)) {
          piece.col += delta;
          piece.rotationIndex = newRot;
          return;
        }
      }
    }
  }

  void softDrop() {
    if (gameOver) return;
    _stepDown();
    _fallTimer = 0;
    score += 1; // padrão Tetris: 1 ponto por célula em soft drop
  }

  void hardDrop() {
    if (gameOver) return;
    final piece = currentPiece;
    if (piece == null) return;
    int dropDistance = 0;
    while (playfield.canPlace(piece.cellsAt(deltaRow: dropDistance + 1))) {
      dropDistance++;
    }
    piece.row += dropDistance;
    score += dropDistance * 2; // padrão Tetris: 2 pontos por célula em hard drop
    _lockAndSpawn();
    _fallTimer = 0;
  }

  /// Troca a peça atual com a peça em HOLD.
  /// Regra clássica do Tetris: só pode ser usado uma vez por peça ativa.
  /// Quando a peça nova travar, libera de novo.
  void hold() {
    if (gameOver) return;
    if (_holdUsedThisTurn) return;
    final piece = currentPiece;
    if (piece == null) return;

    final currentType = piece.tetromino;
    if (heldPiece == null) {
      // Primeira vez segurando: guarda a atual e gera uma nova da fila.
      heldPiece = currentType;
      _spawnNewPiece();
    } else {
      // Troca: a peça em hold volta pro jogo, a atual vai pro hold.
      final swapped = heldPiece!;
      heldPiece = currentType;
      _placePiece(swapped);
    }
    _holdUsedThisTurn = true;
  }

  void restart() {
    playfield.reset();
    score = 0;
    linesCleared = 0;
    level = 1;
    gameOver = false;
    _fallTimer = 0;
    currentPiece = null;
    heldPiece = null;
    _holdUsedThisTurn = false;
    nextQueue.clear();
    _bag.clear();
    _resetAllHolds();
    overlays.remove('GameOver');
    _fillNextQueue();
    _spawnNewPiece();
  }

  // ===== HOLD/STOP para auto-repeat (DAS) =====

  void startHoldLeft() {
    if (gameOver) return;
    moveLeft();
    _holdingLeft = true;
    _leftTimer = 0;
    _leftRepeating = false;
  }

  void stopHoldLeft() {
    _holdingLeft = false;
    _leftRepeating = false;
    _leftTimer = 0;
  }

  void startHoldRight() {
    if (gameOver) return;
    moveRight();
    _holdingRight = true;
    _rightTimer = 0;
    _rightRepeating = false;
  }

  void stopHoldRight() {
    _holdingRight = false;
    _rightRepeating = false;
    _rightTimer = 0;
  }

  void startHoldDown() {
    if (gameOver) return;
    softDrop();
    _holdingDown = true;
    _downTimer = 0;
    _downRepeating = false;
  }

  void stopHoldDown() {
    _holdingDown = false;
    _downRepeating = false;
    _downTimer = 0;
  }

  void _resetAllHolds() {
    _holdingLeft = _holdingRight = _holdingDown = false;
    _leftRepeating = _rightRepeating = _downRepeating = false;
    _leftTimer = _rightTimer = _downTimer = 0;
  }

  // ===== TECLADO =====
  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    final key = event.logicalKey;

    if (event is KeyUpEvent) {
      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.keyA) {
        stopHoldLeft();
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowRight ||
          key == LogicalKeyboardKey.keyD) {
        stopHoldRight();
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.keyS) {
        stopHoldDown();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (gameOver) {
      if (key == LogicalKeyboardKey.keyR) {
        restart();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.keyA) {
      startHoldLeft();
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      startHoldRight();
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.keyS) {
      startHoldDown();
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW) {
      rotate();
    } else if (key == LogicalKeyboardKey.space) {
      hardDrop();
    } else if (key == LogicalKeyboardKey.keyC) {
      hold();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ===== RENDER =====
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _drawBoardBackground(canvas);
    _drawLockedBlocks(canvas);
    _drawCurrentPiece(canvas);
    _drawGhostPiece(canvas);
    _drawLogoPanel(canvas);
    _drawHoldPanel(canvas);
    _drawStatsPanel(canvas);
    _drawNextPanel(canvas);
  }

  /// Painel da LOGO - só desenha o fundo e a borda.
  /// A imagem da logo em si é renderizada por um widget Flutter
  /// (Image.asset) posicionado por cima do GameWidget (main.dart).
  void _drawLogoPanel(Canvas canvas) {
    _drawPanelBackground(canvas, _logoRect);
  }

  void _drawBoardBackground(Canvas canvas) {
    final boardRect = Rect.fromLTWH(
      boardOffset.dx,
      boardOffset.dy,
      cellSize * Playfield.cols,
      cellSize * Playfield.rows,
    );

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1A1F3A), Color(0xFF0A0E27)],
      ).createShader(boardRect);
    canvas.drawRect(boardRect, bgPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFF4A5FD0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(boardRect, borderPaint);

    final gridPaint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 0.5;
    for (int i = 1; i < Playfield.cols; i++) {
      final x = boardOffset.dx + i * cellSize;
      canvas.drawLine(
        Offset(x, boardOffset.dy),
        Offset(x, boardOffset.dy + cellSize * Playfield.rows),
        gridPaint,
      );
    }
    for (int i = 1; i < Playfield.rows; i++) {
      final y = boardOffset.dy + i * cellSize;
      canvas.drawLine(
        Offset(boardOffset.dx, y),
        Offset(boardOffset.dx + cellSize * Playfield.cols, y),
        gridPaint,
      );
    }
  }

  void _drawLockedBlocks(Canvas canvas) {
    for (int r = 0; r < Playfield.rows; r++) {
      for (int c = 0; c < Playfield.cols; c++) {
        final color = playfield.grid[r][c];
        if (color != null) {
          _drawBlock(canvas, r, c, color);
        }
      }
    }
  }

  void _drawCurrentPiece(Canvas canvas) {
    final piece = currentPiece;
    if (piece == null) return;
    for (final cell in piece.currentCells()) {
      if (cell[0] >= 0) {
        _drawBlock(canvas, cell[0], cell[1], piece.tetromino.color);
      }
    }
  }

  void _drawGhostPiece(Canvas canvas) {
    final piece = currentPiece;
    if (piece == null) return;
    int drop = 0;
    while (playfield.canPlace(piece.cellsAt(deltaRow: drop + 1))) {
      drop++;
    }
    if (drop == 0) return;
    final ghostColor = piece.tetromino.color.withValues(alpha: 0.25);
    for (final cell in piece.cellsAt(deltaRow: drop)) {
      if (cell[0] >= 0) {
        _drawBlock(canvas, cell[0], cell[1], ghostColor, isGhost: true);
      }
    }
  }

  void _drawBlock(
    Canvas canvas,
    int row,
    int col,
    Color color, {
    bool isGhost = false,
  }) {
    final rect = Rect.fromLTWH(
      boardOffset.dx + col * cellSize + 1,
      boardOffset.dy + row * cellSize + 1,
      cellSize - 2,
      cellSize - 2,
    );

    if (isGhost) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        paint,
      );
      return;
    }

    final paint = Paint()..color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      paint,
    );

    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(rect.left + 2, rect.top + 2),
      Offset(rect.right - 2, rect.top + 2),
      highlightPaint,
    );
    canvas.drawLine(
      Offset(rect.left + 2, rect.top + 2),
      Offset(rect.left + 2, rect.bottom - 2),
      highlightPaint,
    );
  }

  // ===== PAINÉIS LATERAIS =====

  /// Painel HOLD - peça guardada pelo jogador.
  /// Em layout horizontal: título "HOLD" em cima, peça embaixo (vertical).
  /// Em layout vertical: título "HOLD" à esquerda, peça à direita (lado a lado).
  /// Quando o HOLD foi usado nesta peça, a guardada aparece esmaecida.
  void _drawHoldPanel(Canvas canvas) {
    _drawPanelBackground(canvas, _holdRect);

    if (_isVerticalLayout) {
      // Label "HOLD" centralizado verticalmente à esquerda.
      _drawText(
        canvas, 'HOLD',
        _holdRect.left + 10, _holdRect.top + _holdRect.height / 2 - 7,
        fontSize: 12, bold: true, color: const Color(0xFF00E5FF),
        letterSpacing: 1.6,
      );
      if (heldPiece != null) {
        // Peça ocupa a metade direita do painel.
        const labelWidth = 55.0;
        final available = Rect.fromLTWH(
          _holdRect.left + labelWidth,
          _holdRect.top + 4,
          _holdRect.width - labelWidth - 8,
          _holdRect.height - 8,
        );
        _drawTetrominoInBox(
          canvas, heldPiece!, available,
          dimmed: _holdUsedThisTurn,
        );
      }
    } else {
      // Layout horizontal: título em cima, peça embaixo.
      _drawPanelTitle(canvas, 'HOLD', _holdRect);
      if (heldPiece != null) {
        final available = Rect.fromLTWH(
          _holdRect.left,
          _holdRect.top + 30,
          _holdRect.width,
          _holdRect.height - 38,
        );
        _drawTetrominoInBox(
          canvas, heldPiece!, available,
          dimmed: _holdUsedThisTurn,
        );
      }
    }
  }

  /// Painel STATS - SCORE/LEVEL/LINES.
  /// Em layout horizontal: empilhados verticalmente (canto inferior esq.).
  /// Em layout vertical: lado a lado em linha (faixa no topo).
  void _drawStatsPanel(Canvas canvas) {
    _drawPanelBackground(canvas, _statsRect);

    if (_isVerticalLayout) {
      _drawStatsHorizontalArrangement(canvas);
    } else {
      _drawStatsVerticalArrangement(canvas);
    }
  }

  /// SCORE/LEVEL/LINES empilhados (um abaixo do outro). Usado no horizontal.
  void _drawStatsVerticalArrangement(Canvas canvas) {
    final x = _statsRect.left + 12;
    double y = _statsRect.top + 12;

    _drawText(canvas, 'SCORE', x, y,
        fontSize: 11, color: Colors.white60, letterSpacing: 1.4);
    _drawText(canvas, '$score', x, y + 14,
        fontSize: 20, bold: true, color: const Color(0xFF00E5FF));

    y += 52;
    _drawText(canvas, 'LEVEL', x, y,
        fontSize: 11, color: Colors.white60, letterSpacing: 1.4);
    _drawText(canvas, '$level', x, y + 14, fontSize: 20, bold: true);

    y += 52;
    _drawText(canvas, 'LINES', x, y,
        fontSize: 11, color: Colors.white60, letterSpacing: 1.4);
    _drawText(canvas, '$linesCleared', x, y + 14, fontSize: 20, bold: true);
  }

  /// SCORE/LEVEL/LINES lado a lado em colunas. Usado no vertical.
  void _drawStatsHorizontalArrangement(Canvas canvas) {
    final colWidth = _statsRect.width / 3;
    final centerY = _statsRect.top + _statsRect.height / 2;

    void drawColumn(int index, String label, String value, {Color? valueColor}) {
      final cx = _statsRect.left + colWidth * index + colWidth / 2;
      _drawTextCentered(canvas, label, cx, centerY - 14,
          fontSize: 10, color: Colors.white60, letterSpacing: 1.4);
      _drawTextCentered(canvas, value, cx, centerY + 4,
          fontSize: 18, bold: true,
          color: valueColor ?? Colors.white);
    }

    drawColumn(0, 'SCORE', '$score',
        valueColor: const Color(0xFF00E5FF));
    drawColumn(1, 'LEVEL', '$level');
    drawColumn(2, 'LINES', '$linesCleared');
  }

  /// Painel NEXT - próximas 5 peças.
  /// Em layout horizontal: empilhadas verticalmente (lado direito).
  /// Em layout vertical: dispostas em linha (faixa horizontal).
  void _drawNextPanel(Canvas canvas) {
    _drawPanelBackground(canvas, _nextRect);

    if (_isVerticalLayout) {
      _drawNextHorizontalArrangement(canvas);
    } else {
      _drawNextVerticalArrangement(canvas);
    }
  }

  /// Peças NEXT empilhadas (de cima pra baixo). Usado no layout horizontal.
  void _drawNextVerticalArrangement(Canvas canvas) {
    _drawPanelTitle(canvas, 'NEXT', _nextRect);

    final contentTop = _nextRect.top + 30;
    final contentHeight = _nextRect.height - 38;
    final slotHeight = contentHeight / nextVisible;

    for (int i = 0; i < nextVisible && i < nextQueue.length; i++) {
      final slot = Rect.fromLTWH(
        _nextRect.left,
        contentTop + i * slotHeight,
        _nextRect.width,
        slotHeight,
      );
      _drawTetrominoInBox(
        canvas,
        nextQueue[i],
        slot,
        scaleFactor: i == 0 ? 1.0 : 0.78,
      );
    }
  }

  /// Peças NEXT lado a lado. Usado no layout vertical (celular em pé).
  /// O label "NEXT" fica à esquerda da faixa.
  void _drawNextHorizontalArrangement(Canvas canvas) {
    // Reserva ~50px à esquerda para o label "NEXT".
    const labelWidth = 50.0;
    _drawText(
      canvas, 'NEXT',
      _nextRect.left + 10, _nextRect.top + _nextRect.height / 2 - 7,
      fontSize: 12, bold: true, color: const Color(0xFF00E5FF),
      letterSpacing: 1.6,
    );

    final contentLeft = _nextRect.left + labelWidth;
    final contentWidth = _nextRect.width - labelWidth - 8;
    final slotWidth = contentWidth / nextVisible;

    for (int i = 0; i < nextVisible && i < nextQueue.length; i++) {
      final slot = Rect.fromLTWH(
        contentLeft + i * slotWidth,
        _nextRect.top + 4,
        slotWidth,
        _nextRect.height - 8,
      );
      _drawTetrominoInBox(
        canvas,
        nextQueue[i],
        slot,
        // No vertical, a primeira peça é só ligeiramente maior.
        scaleFactor: i == 0 ? 1.0 : 0.85,
      );
    }
  }

  /// Desenha um tetromino centralizado dentro de uma caixa.
  /// [scaleFactor] permite reduzir o tamanho dos blocos (usado pra
  /// diferenciar a primeira peça da fila das outras).
  /// [dimmed] aplica opacidade reduzida (usado quando o HOLD foi consumido).
  void _drawTetrominoInBox(
    Canvas canvas,
    Tetromino tet,
    Rect box, {
    double scaleFactor = 1.0,
    bool dimmed = false,
  }) {
    final shape = tet.rotations[0];

    // Calcula a bounding box da peça (em células).
    int minRow = 999, maxRow = -1, minCol = 999, maxCol = -1;
    for (final cell in shape) {
      if (cell[0] < minRow) minRow = cell[0];
      if (cell[0] > maxRow) maxRow = cell[0];
      if (cell[1] < minCol) minCol = cell[1];
      if (cell[1] > maxCol) maxCol = cell[1];
    }
    final shapeWidth = maxCol - minCol + 1;
    final shapeHeight = maxRow - minRow + 1;

    // Tamanho da célula: cabe na caixa com margem.
    final cellByWidth = (box.width - 16) / shapeWidth;
    final cellByHeight = (box.height - 8) / shapeHeight;
    final previewCell = min(cellByWidth, cellByHeight) * scaleFactor;

    // Posição inicial pra centralizar a peça na caixa.
    final totalW = previewCell * shapeWidth;
    final totalH = previewCell * shapeHeight;
    final originX = box.left + (box.width - totalW) / 2;
    final originY = box.top + (box.height - totalH) / 2;

    final color = dimmed ? tet.color.withValues(alpha: 0.35) : tet.color;

    for (final cell in shape) {
      final localRow = cell[0] - minRow;
      final localCol = cell[1] - minCol;
      final rect = Rect.fromLTWH(
        originX + localCol * previewCell + 1,
        originY + localRow * previewCell + 1,
        previewCell - 2,
        previewCell - 2,
      );
      final paint = Paint()..color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        paint,
      );
      if (!dimmed) {
        // Highlight 3D igual aos blocos do jogo.
        final highlight = Paint()
          ..color = Colors.white.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawLine(
          Offset(rect.left + 1, rect.top + 1),
          Offset(rect.right - 1, rect.top + 1),
          highlight,
        );
        canvas.drawLine(
          Offset(rect.left + 1, rect.top + 1),
          Offset(rect.left + 1, rect.bottom - 1),
          highlight,
        );
      }
    }
  }

  // ===== HELPERS DE PAINEL =====

  void _drawPanelBackground(Canvas canvas, Rect rect) {
    final bgPaint = Paint()..color = const Color(0xFF1A1F3A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      bgPaint,
    );
    final borderPaint = Paint()
      ..color = const Color(0xFF4A5FD0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      borderPaint,
    );
  }

  void _drawPanelTitle(Canvas canvas, String title, Rect panel) {
    _drawText(
      canvas, title, panel.left + 12, panel.top + 10,
      fontSize: 13, bold: true, color: const Color(0xFF00E5FF),
      letterSpacing: 1.8,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    double x,
    double y, {
    double fontSize = 14,
    bool bold = false,
    Color color = Colors.white,
    double letterSpacing = 0,
  }) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          letterSpacing: letterSpacing > 0
              ? letterSpacing
              : (bold ? 1.2 : 0),
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(x, y));
  }

  /// Desenha texto CENTRALIZADO horizontalmente.
  /// Usado no layout vertical do STATS, onde cada coluna tem um centro.
  void _drawTextCentered(
    Canvas canvas,
    String text,
    double cx,
    double y, {
    double fontSize = 14,
    bool bold = false,
    Color color = Colors.white,
    double letterSpacing = 0,
  }) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          letterSpacing: letterSpacing > 0
              ? letterSpacing
              : (bold ? 1.2 : 0),
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(cx - textPainter.width / 2, y));
  }
}
