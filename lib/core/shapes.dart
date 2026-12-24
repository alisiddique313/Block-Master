import 'dart:math' as math;

/// Single-cell piece included in the classic tray pool.
const singleCellShape = <math.Point<int>>[math.Point(0, 0)];

/// Classic block-puzzle pieces covering 1–9 cells, including 3×3.
/// Wide 2×4 and 4×2 rectangles are intentionally excluded.
const pieceShapes = <List<math.Point<int>>>[
  singleCellShape,
  [math.Point(0, 0), math.Point(1, 0)],
  [math.Point(0, 0), math.Point(0, 1)],
  [math.Point(0, 0), math.Point(1, 0), math.Point(2, 0)],
  [math.Point(0, 0), math.Point(0, 1), math.Point(0, 2)],
  [math.Point(0, 0), math.Point(1, 0), math.Point(0, 1)],
  [math.Point(0, 0), math.Point(0, 1), math.Point(1, 1)],
  [math.Point(0, 0), math.Point(1, 0), math.Point(2, 0), math.Point(3, 0)],
  [math.Point(0, 0), math.Point(0, 1), math.Point(0, 2), math.Point(0, 3)],
  [math.Point(0, 0), math.Point(1, 0), math.Point(0, 1), math.Point(1, 1)],
  [math.Point(0, 0), math.Point(1, 0), math.Point(2, 0), math.Point(1, 1)],
  [math.Point(1, 0), math.Point(0, 1), math.Point(1, 1), math.Point(2, 1)],
  [math.Point(0, 0), math.Point(0, 1), math.Point(1, 1), math.Point(2, 1)],
  [math.Point(0, 0), math.Point(1, 0), math.Point(1, 1), math.Point(2, 1)],
  [math.Point(1, 0), math.Point(2, 0), math.Point(0, 1), math.Point(1, 1)],
  [
    math.Point(0, 0),
    math.Point(1, 0),
    math.Point(2, 0),
    math.Point(0, 1),
    math.Point(1, 1),
  ],
  [
    math.Point(0, 0),
    math.Point(1, 0),
    math.Point(2, 0),
    math.Point(1, 1),
    math.Point(1, 2),
  ],
  [
    math.Point(0, 0),
    math.Point(0, 1),
    math.Point(0, 2),
    math.Point(1, 2),
    math.Point(2, 2),
  ],
  [
    math.Point(2, 0),
    math.Point(0, 1),
    math.Point(1, 1),
    math.Point(2, 1),
    math.Point(0, 2),
  ],
  [
    math.Point(0, 0),
    math.Point(1, 0),
    math.Point(1, 1),
    math.Point(1, 2),
    math.Point(2, 2),
  ],
  [
    math.Point(1, 0),
    math.Point(0, 1),
    math.Point(1, 1),
    math.Point(1, 2),
    math.Point(2, 2),
  ],
  [
    math.Point(0, 0),
    math.Point(1, 0),
    math.Point(2, 0),
    math.Point(0, 1),
    math.Point(1, 1),
    math.Point(2, 1),
    math.Point(0, 2),
    math.Point(1, 2),
    math.Point(2, 2),
  ],
];
