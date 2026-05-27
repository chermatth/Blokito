import 'package:flutter/material.dart';
import 'piece.dart';

/// O tabuleiro de jogo. É uma matriz [rows][cols] onde cada célula guarda
/// a COR do bloco fixado naquela posição (ou null se vazia).
class Playfield {
  static const int cols = 10;
  static const int rows = 20;

  // Matriz de cores. null significa célula vazia.
  late List<List<Color?>> grid;

  Playfield() {
    reset();
  }

  /// Limpa todo o tabuleiro (usado no início e no restart).
  void reset() {
    grid = List.generate(rows, (_) => List.generate(cols, (_) => null));
  }

  /// Verifica se uma posição [r, c] é válida E está vazia.
  bool isCellFree(int r, int c) {
    // Permite linhas negativas (peça começa parcialmente acima do tabuleiro).
    if (c < 0 || c >= cols) return false;
    if (r >= rows) return false;
    if (r < 0) return true;
    return grid[r][c] == null;
  }

  /// Verifica se uma peça pode ocupar as células dadas sem colidir.
  bool canPlace(List<List<int>> cells) {
    for (final cell in cells) {
      if (!isCellFree(cell[0], cell[1])) return false;
    }
    return true;
  }

  /// "Cola" a peça no tabuleiro, marcando suas células com a cor da peça.
  /// Chamado quando a peça pousa (não consegue mais descer).
  void lockPiece(Piece piece) {
    final cells = piece.currentCells();
    for (final cell in cells) {
      final r = cell[0];
      final c = cell[1];
      if (r >= 0 && r < rows && c >= 0 && c < cols) {
        grid[r][c] = piece.tetromino.color;
      }
    }
  }

  /// Remove todas as linhas completas e retorna quantas foram removidas.
  /// Linhas removidas fazem as linhas acima caírem.
  int clearCompleteLines() {
    int linesCleared = 0;
    // Percorre de baixo pra cima.
    for (int r = rows - 1; r >= 0; r--) {
      bool isFull = grid[r].every((cell) => cell != null);
      if (isFull) {
        // Remove a linha e adiciona uma vazia no topo.
        grid.removeAt(r);
        grid.insert(0, List.generate(cols, (_) => null));
        linesCleared++;
        // Reprocessa a mesma linha (que agora tem o conteúdo da linha de cima).
        r++;
      }
    }
    return linesCleared;
  }

  /// Verifica se há blocos na linha 0 (topo) quando uma nova peça não cabe.
  bool isTopBlocked(List<List<int>> cells) {
    return !canPlace(cells);
  }
}
