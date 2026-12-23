import 'dart:math' as math;

import '../../core/shapes.dart';
import '../adventure/adventure_levels.dart';
import '../collectibles/collectible.dart';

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
  List<int> collected = [0, 0, 0];
  List<int> objectives = [5, 5, 5];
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
    _resetBoard();
    refillTray();
  }

  void startAdventure(int adventureLevelNumber) {
    final config = adventureLevel(adventureLevelNumber);
    adventure = true;
    level = config.number;
    objectives = List<int>.of(config.objectives);
    _resetBoard();
    for (final seed in config.seeds) {
      board[seed.row][seed.col] = seed.color;
      relics[seed.row][seed.col] = seed.relic;
    }
    refillTray();
  }

  void _resetBoard() {
    board = _emptyBoard();
    relics = _emptyBoard();
    collected = [0, 0, 0];
    score = 0;
    combo = 0;
    tray = [];
  }

  void refillTray() {
    tray = List.generate(3, (slot) => _dealPiece(slot));
    _offerClassicRescueIfNeeded();
  }

  TrayPiece _dealPiece(int slot) {
    final shape = pieceShapes[random.nextInt(pieceShapes.length)];
    final items = List<int>.filled(shape.length, -1);
    if (adventure && shape.isNotEmpty) {
      items[random.nextInt(shape.length)] =
          (level + slot + collected.fold<int>(0, (a, b) => a + b)) %
              collectibles.length;
    }
    return TrayPiece(
      cells: shape,
      color: random.nextInt(6),
      items: items,
    );
  }

  int get emptyCellCount {
    var empty = 0;
    for (final row in board) {
      for (final cell in row) {
        if (cell < 0) empty++;
      }
    }
    return empty;
  }

  int get remainingTrayPieces => tray.where((piece) => !piece.isEmpty).length;

  void _offerClassicRescueIfNeeded() {
    if (adventure || emptyCellCount == 0) return;
    final remaining = remainingTrayPieces;
    if (remaining == 0 || remaining > 2) return;
    if (hasMove()) return;
    final slot = tray.indexWhere((piece) => !piece.isEmpty);
    if (slot < 0) return;
    tray[slot] = TrayPiece(
      cells: singleCellShape,
      color: tray[slot].color,
      items: const [-1],
    );
  }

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
    for (var cell = 0; cell < piece.cells.length; cell++) {
      final point = piece.cells[cell];
      final r = row + point.y;
      final c = col + point.x;
      board[r][c] = piece.color;
      relics[r][c] = cell < piece.items.length ? piece.items[cell] : -1;
      placedCells.add(r * size + c);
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
    if (adventure) {
      for (final cell in clearedCells) {
        final item = relics[cell ~/ size][cell % size];
        relics[cell ~/ size][cell % size] = -1;
        if (item >= 0 &&
            item < collected.length &&
            collected[item] < objectives[item]) {
          collected[item]++;
          pickups.add(CollectiblePickup(item: item, cell: cell));
        }
      }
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
    if (tray.every((entry) => entry.isEmpty)) {
      refillTray();
    } else {
      _offerClassicRescueIfNeeded();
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

  bool get objectivesComplete {
    if (!adventure) return false;
    for (var i = 0; i < collectibles.length; i++) {
      if (collected[i] < objectives[i]) return false;
    }
    return true;
  }

  int remaining(int item) =>
      (objectives[item] - collected[item]).clamp(0, objectives[item]);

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
