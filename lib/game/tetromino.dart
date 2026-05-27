import 'package:flutter/material.dart';

/// Representa um dos 7 tipos clássicos de peças do Tetris.
/// Cada peça tem 4 rotações pré-calculadas (mesmo que algumas sejam iguais).
enum TetrominoType { i, o, t, s, z, l, j }

class Tetromino {
  final TetrominoType type;
  final Color color;
  // Lista com 4 rotações. Cada rotação é uma lista de 4 células [linha, coluna].
  final List<List<List<int>>> rotations;

  const Tetromino({
    required this.type,
    required this.color,
    required this.rotations,
  });

  /// Catálogo completo das 7 peças clássicas.
  static final List<Tetromino> all = [
    // Peça I - ciano - linha horizontal/vertical
    const Tetromino(
      type: TetrominoType.i,
      color: Color(0xFF00E5FF),
      rotations: [
        [[1, 0], [1, 1], [1, 2], [1, 3]],
        [[0, 2], [1, 2], [2, 2], [3, 2]],
        [[2, 0], [2, 1], [2, 2], [2, 3]],
        [[0, 1], [1, 1], [2, 1], [3, 1]],
      ],
    ),
    // Peça O - amarelo - quadrado (não rotaciona)
    const Tetromino(
      type: TetrominoType.o,
      color: Color(0xFFFFD600),
      rotations: [
        [[0, 1], [0, 2], [1, 1], [1, 2]],
        [[0, 1], [0, 2], [1, 1], [1, 2]],
        [[0, 1], [0, 2], [1, 1], [1, 2]],
        [[0, 1], [0, 2], [1, 1], [1, 2]],
      ],
    ),
    // Peça T - roxo - formato de T
    const Tetromino(
      type: TetrominoType.t,
      color: Color(0xFFAA00FF),
      rotations: [
        [[0, 1], [1, 0], [1, 1], [1, 2]],
        [[0, 1], [1, 1], [1, 2], [2, 1]],
        [[1, 0], [1, 1], [1, 2], [2, 1]],
        [[0, 1], [1, 0], [1, 1], [2, 1]],
      ],
    ),
    // Peça S - verde
    const Tetromino(
      type: TetrominoType.s,
      color: Color(0xFF00E676),
      rotations: [
        [[0, 1], [0, 2], [1, 0], [1, 1]],
        [[0, 1], [1, 1], [1, 2], [2, 2]],
        [[1, 1], [1, 2], [2, 0], [2, 1]],
        [[0, 0], [1, 0], [1, 1], [2, 1]],
      ],
    ),
    // Peça Z - vermelho
    const Tetromino(
      type: TetrominoType.z,
      color: Color(0xFFFF1744),
      rotations: [
        [[0, 0], [0, 1], [1, 1], [1, 2]],
        [[0, 2], [1, 1], [1, 2], [2, 1]],
        [[1, 0], [1, 1], [2, 1], [2, 2]],
        [[0, 1], [1, 0], [1, 1], [2, 0]],
      ],
    ),
    // Peça L - laranja
    const Tetromino(
      type: TetrominoType.l,
      color: Color(0xFFFF9100),
      rotations: [
        [[0, 2], [1, 0], [1, 1], [1, 2]],
        [[0, 1], [1, 1], [2, 1], [2, 2]],
        [[1, 0], [1, 1], [1, 2], [2, 0]],
        [[0, 0], [0, 1], [1, 1], [2, 1]],
      ],
    ),
    // Peça J - azul
    const Tetromino(
      type: TetrominoType.j,
      color: Color(0xFF2979FF),
      rotations: [
        [[0, 0], [1, 0], [1, 1], [1, 2]],
        [[0, 1], [0, 2], [1, 1], [2, 1]],
        [[1, 0], [1, 1], [1, 2], [2, 2]],
        [[0, 1], [1, 1], [2, 0], [2, 1]],
      ],
    ),
  ];
}
