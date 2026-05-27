import 'tetromino.dart';

/// Esse arquivo representa uma peça ATIVA no tabuleiro.
/// Esta classe carrega estado: posição atual no grid e qual rotação está sendo usada.
class Piece {
  final Tetromino tetromino;
  int row; // linha atual no grid (canto superior da peça)
  int col; // coluna atual no grid (canto esquerdo da peça)
  int rotationIndex;

  Piece({
    required this.tetromino,
    required this.row,
    required this.col,
    this.rotationIndex = 0,
  });

  /// Retorna as células ocupadas pela peça no grid, levando em conta
  /// posição e rotação atuais. Cada célula é [linha, coluna].
  List<List<int>> currentCells() {
    final shape = tetromino.rotations[rotationIndex];
    return shape.map((cell) => [cell[0] + row, cell[1] + col]).toList();
  }

  /// Retorna as células que a peça OCUPARIA se aplicássemos os deltas dados.
  List<List<int>> cellsAt({
    int deltaRow = 0,
    int deltaCol = 0,
    int? rotation,
  }) {
    final rotIndex = rotation ?? rotationIndex;
    final shape = tetromino.rotations[rotIndex];
    return shape
        .map((cell) => [cell[0] + row + deltaRow, cell[1] + col + deltaCol])
        .toList();
  }

  int nextRotation() => (rotationIndex + 1) % 4;
}
