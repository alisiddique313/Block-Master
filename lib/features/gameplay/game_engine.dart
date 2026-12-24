import 'dart:math' as math;

import '../../core/shapes.dart';
import '../adventure/adventure_levels.dart';

class TrayPiece {
  TrayPiece({
    required this.cells,
    required this.color,
    required this.items,
  });

  final List<math.Point<int>> cells;
  final int color;
  final List<int> items;

  bool get isEmpty => cells.isEmpty;

  TrayPiece cleared() =>
      TrayPiece(cells: const [], color: color, items: const []);

  TrayPiece filledWithCollectible(int item) => TrayPiece(
        cells: cells,
        color: color,
        items: List<int>.filled(cells.length, item),
      );
}

class CollectiblePickup {
  const CollectiblePickup({required this.item, required this.cell});
  final int item;
  final int cell;
}

class PlaceResult {
  const PlaceResult({
    required this.placed,
    required this.placedCells,
    required this.clearedCells,
    required this.rows,
    required this.cols,
    required this.pickups,
    required this.scoreDelta,
    required this.clearBonus,
    required this.combo,
    required this.celebration,
    required this.adventureComplete,
    required this.gameOver,
  });

  final bool placed;
  final Set<int> placedCells;
  final Set<int> clearedCells;
  final List<int> rows;
  final List<int> cols;
  final List<CollectiblePickup> pickups;
  final int scoreDelta;
  final int clearBonus;
  final int combo;
  final String celebration;
  final bool adventureComplete;
  final bool gameOver;

  int get clearedLines => rows.length + cols.length;
}

class GameEngine {
  GameEngine({math.Random? random}) : random = random ?? math.Random();

  static const size = 8;
  final math.Random random;

  List<List<int>> board = _emptyBoard();
  List<List<int>> relics = _emptyBoard();
  List<TrayPiece> tray = [];
  List<int> collected = [0, 0];
  List<int> objectives = [10, 12];
  List<int> activeCollectibles = [0, 1];
  int score = 0;
  int combo = 0;
  bool adventure = false;
  int level = 1;

  static List<List<int>> _emptyBoard() =>
      List.generate(size, (_) => List.filled(size, -1));

  void startClassic() {
    adventure = false;
    level = 1;
    objectives = [0, 0, 0];
    collected = [0, 0, 0];
    activeCollectibles = [0, 1, 2];
    _resetBoard();
    refillTray();
  }

  void startAdventure(int adventureLevelNumber) {
    final config = adventureLevel(adventureLevelNumber);
    adventure = true;
    level = config.number;
    activeCollectibles = List<int>.of(config.collectibleIds);
    objectives = List<int>.of(config.objectives);
    collected = List<int>.filled(objectives.length, 0);
    _resetBoard(keepCollectibles: true);
    for (final seed in config.seeds) {
      board[seed.row][seed.col] = seed.color;
      relics[seed.row][seed.col] = seed.relic;
    }
    refillTray();
  }

  void _resetBoard({bool keepCollectibles = false}) {
    board = _emptyBoard();
    relics = _emptyBoard();
    if (!keepCollectibles) {
      collected = List<int>.filled(objectives.length, 0);
    } else {
      collected = List<int>.filled(objectives.length, 0);
    }
    score = 0;
    combo = 0;
    tray = [];
  }

  void refillTray() {
    final pool = _smartShapePool();
    tray = List.generate(3, (slot) => _dealPiece(slot, pool));
    if (pool.isNotEmpty && tray.every((piece) => !_fitsAnywhere(piece.cells))) {
      tray[0] = _dealPiece(0, pool);
    }
  }

  List<List<math.Point<int>>> _smartShapePool() {
    final fitting = [
      for (final shape in pieceShapes)
        if (_fitsAnywhere(shape)) shape,
    ];
    if (fitting.isEmpty) return const [];

    final space = _readBoardSpace();
    final matched = [
      for (final shape in fitting)
        if (_shapeMatchesSpace(shape, space)) shape,
    ];
    return matched.isNotEmpty ? matched : fitting;
  }

  TrayPiece _dealPiece(int slot, List<List<math.Point<int>>> pool) {
    final choices = pool.isEmpty ? pieceShapes : pool;
    final shape = choices[random.nextInt(choices.length)];
    final items = List<int>.filled(shape.length, -1);
    if (adventure && shape.isNotEmpty && activeCollectibles.isNotEmpty) {
      items[random.nextInt(shape.length)] = activeCollectibles[
          (level + slot + collected.fold<int>(0, (a, b) => a + b)) %
              activeCollectibles.length];
    }
    return TrayPiece(
      cells: shape,
      color: random.nextInt(6),
      items: items,
    );
  }

  bool _fitsAnywhere(List<math.Point<int>> shape) {
    for (var row = 0; row < size; row++) {
      for (var col = 0; col < size; col++) {
        if (fits(shape, row, col)) return true;
      }
    }
    return false;
  }

  _BoardSpace _readBoardSpace() {
    var emptyCells = 0;
    var maxRowGap = 0;
    var maxColGap = 0;
    var largestRegion = 0;
    final seen = List.generate(size, (_) => List.filled(size, false));

    for (var row = 0; row < size; row++) {
      var run = 0;
      for (var col = 0; col < size; col++) {
        if (board[row][col] < 0) {
          emptyCells++;
          run++;
          if (run > maxRowGap) maxRowGap = run;
        } else {
          run = 0;
        }
      }
    }
    for (var col = 0; col < size; col++) {
      var run = 0;
      for (var row = 0; row < size; row++) {
        if (board[row][col] < 0) {
          run++;
          if (run > maxColGap) maxColGap = run;
        } else {
          run = 0;
        }
      }
    }
    for (var row = 0; row < size; row++) {
      for (var col = 0; col < size; col++) {
        if (board[row][col] >= 0 || seen[row][col]) continue;
        largestRegion = math.max(
          largestRegion,
          _floodEmptyRegion(row, col, seen),
        );
      }
    }
    return _BoardSpace(
      emptyCells: emptyCells,
      maxRowGap: maxRowGap,
      maxColGap: maxColGap,
      largestRegion: largestRegion,
    );
  }

  int _floodEmptyRegion(int startRow, int startCol, List<List<bool>> seen) {
    final queue = <math.Point<int>>[math.Point(startCol, startRow)];
    seen[startRow][startCol] = true;
    var count = 0;
    while (queue.isNotEmpty) {
      final cell = queue.removeLast();
      count++;
      for (final delta in const [
        math.Point(1, 0),
        math.Point(-1, 0),
        math.Point(0, 1),
        math.Point(0, -1),
      ]) {
        final row = cell.y + delta.y;
        final col = cell.x + delta.x;
        if (row < 0 ||
            col < 0 ||
            row >= size ||
            col >= size ||
            seen[row][col] ||
            board[row][col] >= 0) {
          continue;
        }
        seen[row][col] = true;
        queue.add(math.Point(col, row));
      }
    }
    return count;
  }

  bool _shapeMatchesSpace(
    List<math.Point<int>> shape,
    _BoardSpace space,
  ) {
    if (shape.isEmpty) return false;
    final width = shape.map((cell) => cell.x).reduce(math.max) -
        shape.map((cell) => cell.x).reduce(math.min) +
        1;
    final height = shape.map((cell) => cell.y).reduce(math.max) -
        shape.map((cell) => cell.y).reduce(math.min) +
        1;
    if (shape.length > space.largestRegion) return false;
    if (width > space.maxRowGap && height > space.maxColGap) return false;
    if (space.emptyCells <= 10) return shape.length <= 3;
    if (space.emptyCells <= 18) return shape.length <= 5;
    if (space.largestRegion < 9) return shape.length < 9;
    return true;
  }

  int get remainingTrayPieces => tray.where((piece) => !piece.isEmpty).length;

  bool fits(List<math.Point<int>> shape, int row, int col) {
    for (final point in shape) {
      final r = row + point.y;
      final c = col + point.x;
      if (r < 0 || c < 0 || r >= size || c >= size || board[r][c] != -1) {
        return false;
      }
    }
    return true;
  }

  bool hasMove() {
    for (final piece in tray.where((piece) => !piece.isEmpty)) {
      for (var row = 0; row < size; row++) {
        for (var col = 0; col < size; col++) {
          if (fits(piece.cells, row, col)) return true;
        }
      }
    }
    return false;
  }

  ({Set<int> rows, Set<int> cols}) previewClears(
    List<math.Point<int>> shape,
    int row,
    int col,
    int color,
  ) {
    if (!fits(shape, row, col)) {
      return (rows: <int>{}, cols: <int>{});
    }
    final simulated = [for (final line in board) List<int>.of(line)];
    for (final point in shape) {
      simulated[row + point.y][col + point.x] = color;
    }
    final rows = <int>{
      for (var r = 0; r < size; r++)
        if (simulated[r].every((value) => value >= 0)) r,
    };
    final cols = <int>{
      for (var c = 0; c < size; c++)
        if (List.generate(size, (r) => simulated[r][c])
            .every((value) => value >= 0))
          c,
    };
    return (rows: rows, cols: cols);
  }

  PlaceResult place(int index, int row, int col) {
    if (index < 0 || index >= tray.length || tray[index].isEmpty) {
      return _rejected();
    }
    final piece = tray[index];
    if (!fits(piece.cells, row, col)) return _rejected();

    final placedCells = <int>{};
    var lowestPlacedRow = row;
    for (var cell = 0; cell < piece.cells.length; cell++) {
      final point = piece.cells[cell];
      final r = row + point.y;
      final c = col + point.x;
      board[r][c] = piece.color;
      relics[r][c] = cell < piece.items.length ? piece.items[cell] : -1;
      placedCells.add(r * size + c);
      if (r > lowestPlacedRow) lowestPlacedRow = r;
    }

    var scoreDelta = piece.cells.length * 10;
    final rows = [
      for (var r = 0; r < size; r++)
        if (board[r].every((value) => value >= 0)) r,
    ];
    final cols = [
      for (var c = 0; c < size; c++)
        if (List.generate(size, (r) => board[r][c])
            .every((value) => value >= 0))
          c,
    ];
    final clearedCells = <int>{};
    for (final r in rows) {
      for (var c = 0; c < size; c++) {
        clearedCells.add(r * size + c);
      }
    }
    for (final c in cols) {
      for (var r = 0; r < size; r++) {
        clearedCells.add(r * size + c);
      }
    }

    final pickups = <CollectiblePickup>[];
    if (adventure && (rows.isNotEmpty || cols.isNotEmpty)) {
      for (final cell in clearedCells) {
        _collectRelicAt(cell ~/ size, cell % size, pickups);
      }
      _collectRemainingBelow(
        rows: rows,
        cols: cols,
        lowestPlacedRow: lowestPlacedRow,
        clearedCells: clearedCells,
        pickups: pickups,
      );
    }

    var clearBonus = 0;
    var celebration = '';
    if (rows.isNotEmpty || cols.isNotEmpty) {
      combo++;
      final lines = rows.length + cols.length;
      final multiplier = combo;
      clearBonus = (lines * 100 + (lines > 1 ? lines * 50 : 0)) * multiplier +
          (combo > 1 ? combo * 25 : 0);
      scoreDelta += clearBonus;
      celebration = combo >= 3 || lines >= 3
          ? 'FANTASTIC!'
          : (combo >= 2 || lines >= 2 ? 'AMAZING!' : 'EXCELLENT!');
      for (final cell in clearedCells) {
        board[cell ~/ size][cell % size] = -1;
        relics[cell ~/ size][cell % size] = -1;
      }
    } else {
      combo = 0;
    }

    score += scoreDelta;
    tray[index] = piece.cleared();
    if (adventure && (rows.isNotEmpty || cols.isNotEmpty)) {
      _fillLeftoverTrayCollectables();
    }
    if (tray.every((entry) => entry.isEmpty)) {
      refillTray();
    }

    final adventureComplete = adventure && objectivesComplete;
    final gameOver = adventureComplete || !hasMove();
    return PlaceResult(
      placed: true,
      placedCells: placedCells,
      clearedCells: clearedCells,
      rows: rows,
      cols: cols,
      pickups: pickups,
      scoreDelta: scoreDelta,
      clearBonus: clearBonus,
      combo: combo,
      celebration: celebration,
      adventureComplete: adventureComplete,
      gameOver: gameOver,
    );
  }

  void _fillLeftoverTrayCollectables() {
    for (var i = 0; i < tray.length; i++) {
      final piece = tray[i];
      if (piece.isEmpty) continue;
      var item = -1;
      for (final value in piece.items) {
        if (value >= 0) {
          item = value;
          break;
        }
      }
      if (item < 0) continue;
      tray[i] = piece.filledWithCollectible(item);
    }
  }

  void _collectRelicAt(int row, int col, List<CollectiblePickup> pickups) {
    final item = relics[row][col];
    if (item < 0) return;
    relics[row][col] = -1;
    final slot = activeCollectibles.indexOf(item);
    if (slot >= 0 &&
        slot < collected.length &&
        collected[slot] < objectives[slot]) {
      collected[slot]++;
      pickups.add(CollectiblePickup(item: item, cell: row * size + col));
    }
  }

  void _collectRemainingBelow({
    required List<int> rows,
    required List<int> cols,
    required int lowestPlacedRow,
    required Set<int> clearedCells,
    required List<CollectiblePickup> pickups,
  }) {
    final belowRow = rows.isNotEmpty ? rows.reduce(math.min) : lowestPlacedRow;
    for (var r = belowRow + 1; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final cell = r * size + c;
        if (clearedCells.contains(cell)) continue;
        if (board[r][c] < 0) continue;
        _collectRelicAt(r, c, pickups);
      }
    }
    if (rows.isEmpty && cols.isNotEmpty) {
      return;
    }
  }

  bool get objectivesComplete {
    if (!adventure) return false;
    for (var i = 0; i < objectives.length; i++) {
      if (collected[i] < objectives[i]) return false;
    }
    return true;
  }

  int remaining(int item) {
    if (item < 0 || item >= objectives.length) return 0;
    return (objectives[item] - collected[item]).clamp(0, objectives[item]);
  }

  PlaceResult _rejected() => const PlaceResult(
        placed: false,
        placedCells: {},
        clearedCells: {},
        rows: [],
        cols: [],
        pickups: [],
        scoreDelta: 0,
        clearBonus: 0,
        combo: 0,
        celebration: '',
        adventureComplete: false,
        gameOver: false,
      );
}

class _BoardSpace {
  const _BoardSpace({
    required this.emptyCells,
    required this.maxRowGap,
    required this.maxColGap,
    required this.largestRegion,
  });

  final int emptyCells;
  final int maxRowGap;
  final int maxColGap;
  final int largestRegion;
}
