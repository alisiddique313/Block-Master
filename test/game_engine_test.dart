import 'dart:math' as math;

import 'package:block_master/core/shapes.dart';
import 'package:block_master/features/adventure/adventure_levels.dart';
import 'package:block_master/features/gameplay/game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_master/features/progression/progress_store.dart';

void main() {
  test('rejects invalid placement and accepts a valid one', () {
    final engine = GameEngine(random: math.Random(1))..startClassic();
    engine.board[0][0] = 1;
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 2,
      items: const [-1],
    );
    expect(engine.place(0, 0, 0).placed, isFalse);
    expect(engine.place(0, 0, 1).placed, isTrue);
    expect(engine.board[0][1], 2);
  });

  test('clears a full row and awards score', () {
    final engine = GameEngine(random: math.Random(2))..startClassic();
    for (var col = 0; col < 7; col++) {
      engine.board[0][col] = 1;
    }
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 3,
      items: const [-1],
    );
    final result = engine.place(0, 0, 7);
    expect(result.rows, [0]);
    expect(result.clearedLines, 1);
    expect(engine.board[0].every((value) => value == -1), isTrue);
    expect(result.scoreDelta, 110);
    expect(engine.score, 110);
    expect(engine.combo, 1);
    expect(result.celebration, 'EXCELLENT!');
  });

  test('clears a full column', () {
    final engine = GameEngine(random: math.Random(3))..startClassic();
    for (var row = 0; row < 7; row++) {
      engine.board[row][2] = 1;
    }
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 4,
      items: const [-1],
    );
    final result = engine.place(0, 7, 2);
    expect(result.cols, [2]);
    expect(
      List.generate(8, (row) => engine.board[row][2])
          .every((value) => value == -1),
      isTrue,
    );
  });

  test('clears a row and column together without double-counting a gem', () {
    final engine = GameEngine(random: math.Random(4))..startAdventure(1);
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = -1;
        engine.relics[row][col] = -1;
      }
    }
    for (var i = 0; i < 8; i++) {
      engine.board[3][i] = 1;
      engine.board[i][3] = 1;
      engine.relics[3][i] = -1;
      engine.relics[i][3] = -1;
    }
    engine.board[3][3] = -1;
    engine.relics[3][3] = 0;
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 0,
      items: const [0],
    );
    final before = engine.collected[0];
    final result = engine.place(0, 3, 3);
    expect(result.rows, contains(3));
    expect(result.cols, contains(3));
    expect(
        result.pickups.where((pickup) => pickup.cell == 3 * 8 + 3).length, 1);
    expect(engine.collected[0], before + 1);
    expect(engine.remaining(0), engine.objectives[0] - 1);
  });

  test('combo increases on consecutive clears and resets after a quiet place',
      () {
    final engine = GameEngine(random: math.Random(5))..startClassic();
    void fillRowExceptLast(int row) {
      for (var col = 0; col < 7; col++) {
        engine.board[row][col] = 1;
      }
    }

    fillRowExceptLast(0);
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 1,
      items: const [-1],
    );
    engine.place(0, 0, 7);
    expect(engine.combo, 1);
    expect(engine.score, 110);

    fillRowExceptLast(1);
    engine.tray[1] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 1,
      items: const [-1],
    );
    final second = engine.place(1, 1, 7);
    expect(engine.combo, 2);
    expect(second.celebration, 'AMAZING!');
    expect(second.clearBonus, 250);

    engine.tray[2] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 2,
      items: const [-1],
    );
    engine.place(2, 4, 4);
    expect(engine.combo, 0);
  });

  test('detects game over when no tray piece can fit', () {
    final engine = GameEngine(random: math.Random(6))..startClassic();
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = 1;
      }
    }
    engine.board[0][0] = -1;
    for (var row = 0; row < 8; row++) {
      engine.board[row][(row + 1) % 8] = -1;
    }
    engine.tray = [
      TrayPiece(cells: const [math.Point(0, 0)], color: 0, items: const [-1]),
      TrayPiece(
        cells: const [math.Point(0, 0), math.Point(1, 0)],
        color: 1,
        items: const [-1, -1],
      ),
      TrayPiece(
        cells: const [math.Point(0, 0), math.Point(0, 1)],
        color: 2,
        items: const [-1, -1],
      ),
    ];
    final finished = engine.place(0, 0, 0);
    expect(finished.clearedLines, 0);
    expect(finished.gameOver, isTrue);
    expect(engine.hasMove(), isFalse);
    expect(engine.tray[1].cells.length, 2);
    expect(engine.tray[2].cells.length, 2);
  });

  test('adventure blast collects remaining stones below the cleared line', () {
    final engine = GameEngine(random: math.Random(12))..startAdventure(1);
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = -1;
        engine.relics[row][col] = -1;
      }
    }
    for (var col = 0; col < 7; col++) {
      engine.board[2][col] = 1;
    }
    engine.board[5][3] = 2;
    engine.relics[5][3] = engine.activeCollectibles[0];
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 0,
      items: const [-1],
    );
    final before = engine.collected[0];
    final result = engine.place(0, 2, 7);
    expect(result.rows, [2]);
    expect(engine.relics[5][3], -1);
    expect(engine.board[5][3], 2);
    expect(engine.collected[0], before + 1);
    expect(result.pickups, isNotEmpty);
  });

  test('adventure blast fills leftover tray pieces with their collectable', () {
    final engine = GameEngine(random: math.Random(13))..startAdventure(1);
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = -1;
        engine.relics[row][col] = -1;
      }
    }
    for (var col = 0; col < 7; col++) {
      engine.board[0][col] = 1;
    }
    final gem = engine.activeCollectibles[0];
    engine.tray = [
      TrayPiece(cells: const [math.Point(0, 0)], color: 0, items: const [-1]),
      TrayPiece(
        cells: const [
          math.Point(0, 0),
          math.Point(1, 0),
          math.Point(0, 1),
          math.Point(1, 1),
        ],
        color: 1,
        items: [-1, gem, -1, -1],
      ),
      TrayPiece(
        cells: const [math.Point(0, 0), math.Point(1, 0)],
        color: 2,
        items: const [-1, -1],
      ),
    ];
    final result = engine.place(0, 0, 7);
    expect(result.rows, [0]);
    expect(engine.tray[1].items, [gem, gem, gem, gem]);
    expect(engine.tray[2].items, [-1, -1]);
  });

  test('adventure quiet place does not fill leftover tray collectables', () {
    final engine = GameEngine(random: math.Random(14))..startAdventure(1);
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = -1;
        engine.relics[row][col] = -1;
      }
    }
    final gem = engine.activeCollectibles[0];
    engine.tray = [
      TrayPiece(cells: const [math.Point(0, 0)], color: 0, items: const [-1]),
      TrayPiece(
        cells: const [
          math.Point(0, 0),
          math.Point(1, 0),
          math.Point(0, 1),
          math.Point(1, 1),
        ],
        color: 1,
        items: [-1, gem, -1, -1],
      ),
      TrayPiece(
        cells: const [math.Point(0, 0)],
        color: 2,
        items: const [-1],
      ),
    ];
    final result = engine.place(0, 6, 6);
    expect(result.clearedLines, 0);
    expect(engine.tray[1].items, [-1, gem, -1, -1]);
  });

  test('classic blast does not fill leftover tray collectables', () {
    final engine = GameEngine(random: math.Random(15))..startClassic();
    for (var col = 0; col < 7; col++) {
      engine.board[0][col] = 1;
    }
    engine.tray = [
      TrayPiece(cells: const [math.Point(0, 0)], color: 0, items: const [-1]),
      TrayPiece(
        cells: const [
          math.Point(0, 0),
          math.Point(1, 0),
          math.Point(0, 1),
          math.Point(1, 1),
        ],
        color: 1,
        items: const [-1, 0, -1, -1],
      ),
      TrayPiece(
        cells: const [math.Point(0, 0)],
        color: 2,
        items: const [-1],
      ),
    ];
    final result = engine.place(0, 0, 7);
    expect(result.rows, [0]);
    expect(engine.tray[1].items, [-1, 0, -1, -1]);
  });

  test('classic game over still happens when a fresh tray cannot fit', () {
    final engine = GameEngine(random: math.Random(6))..startClassic();
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = 1;
      }
    }
    for (var row = 0; row < 8; row++) {
      engine.board[row][(row + 1) % 8] = -1;
    }
    engine.tray = [
      TrayPiece(
        cells: const [math.Point(0, 0), math.Point(1, 0)],
        color: 0,
        items: const [-1, -1],
      ),
      TrayPiece(
        cells: const [math.Point(0, 0), math.Point(1, 0)],
        color: 1,
        items: const [-1, -1],
      ),
      TrayPiece(
        cells: const [math.Point(0, 0), math.Point(0, 1)],
        color: 2,
        items: const [-1, -1],
      ),
    ];
    expect(engine.remainingTrayPieces, 3);
    expect(engine.hasMove(), isFalse);
  });

  test('piece set includes 3x3 and excludes 2x4 and 4x2 blocks', () {
    expect(pieceShapes.any((shape) => shape.length == 9), isTrue);
    expect(
      pieceShapes.any((shape) =>
          shape.length == 8 &&
          shape.map((cell) => cell.x).toSet().length == 4 &&
          shape.map((cell) => cell.y).toSet().length == 2),
      isFalse,
    );
    expect(
      pieceShapes.any((shape) =>
          shape.length == 8 &&
          shape.map((cell) => cell.x).toSet().length == 2 &&
          shape.map((cell) => cell.y).toSet().length == 4),
      isFalse,
    );
  });

  test('refill deals pieces that fit the empty space left on the board', () {
    final engine = GameEngine(random: math.Random(21))..startClassic();
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = 1;
      }
    }
    engine.board[7][5] = -1;
    engine.board[7][6] = -1;
    engine.board[7][7] = -1;
    engine.tray = [
      TrayPiece(cells: const [math.Point(0, 0)], color: 0, items: const [-1]),
      TrayPiece(cells: const [], color: 1, items: const []),
      TrayPiece(cells: const [], color: 2, items: const []),
    ];
    final placed = engine.place(0, 7, 5);
    expect(placed.placed, isTrue);
    expect(engine.tray, hasLength(3));
    final emptyCells =
        engine.board.expand((row) => row).where((cell) => cell < 0).length;
    expect(emptyCells, greaterThan(0));
    expect(
      engine.tray.every((piece) {
        if (piece.cells.length > emptyCells) return false;
        for (var row = 0; row < 8; row++) {
          for (var col = 0; col < 8; col++) {
            if (engine.fits(piece.cells, row, col)) return true;
          }
        }
        return false;
      }),
      isTrue,
    );
  });

  test('tight leftover holes get small matching tray pieces', () {
    final engine = GameEngine(random: math.Random(22))..startClassic();
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = 1;
      }
      engine.board[row][row] = -1;
    }
    engine.board[3][6] = -1;
    engine.tray = [
      TrayPiece(cells: const [math.Point(0, 0)], color: 0, items: const [-1]),
      TrayPiece(cells: const [], color: 1, items: const []),
      TrayPiece(cells: const [], color: 2, items: const []),
    ];
    final placed = engine.place(0, 3, 6);
    expect(placed.placed, isTrue);
    expect(placed.clearedLines, 0);
    expect(
      engine.tray.every((piece) {
        if (piece.cells.length != 1) return false;
        for (var row = 0; row < 8; row++) {
          for (var col = 0; col < 8; col++) {
            if (engine.fits(piece.cells, row, col)) return true;
          }
        }
        return false;
      }),
      isTrue,
    );
    expect(engine.hasMove(), isTrue);
  });

  test('adventure level 1 keeps the original seeded relic cell', () {
    final engine = GameEngine(random: math.Random(7))..startAdventure(1);
    expect(engine.board[0][1], 4);
    expect(engine.relics[0][1], engine.activeCollectibles[0]);
    expect(engine.remaining(0), engine.objectives[0]);
    expect(engine.remaining(1), engine.objectives[1]);
    expect(engine.objectives[0], greaterThan(5));
    expect(engine.activeCollectibles,
        isNot(equals(adventureLevel(2).collectibleIds)));
  });

  test('thirty adventure layouts are unique and never start with a full line',
      () {
    expect(adventureLayoutsAreUnique(), isTrue);
    for (var level = 1; level <= adventureLevelCount; level++) {
      final engine = GameEngine(random: math.Random(level))
        ..startAdventure(level);
      for (var row = 0; row < 8; row++) {
        expect(engine.board[row].every((value) => value >= 0), isFalse);
      }
      for (var col = 0; col < 8; col++) {
        expect(
          List.generate(8, (row) => engine.board[row][col])
              .every((value) => value >= 0),
          isFalse,
        );
      }
    }
  });

  test('adventure completes only after every objective is collected', () {
    final engine = GameEngine(random: math.Random(8))..startAdventure(1);
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        engine.board[row][col] = -1;
        engine.relics[row][col] = -1;
      }
    }
    engine.objectives = [1, 0];
    engine.collected = [0, 0];
    engine.activeCollectibles = [0, 1];
    for (var col = 0; col < 7; col++) {
      engine.board[5][col] = 1;
      engine.relics[5][col] = -1;
    }
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 0,
      items: const [0],
    );
    final result = engine.place(0, 5, 7);
    expect(result.adventureComplete, isTrue);
    expect(engine.remaining(0), 0);
  });

  test('placing a single cell on an empty board scores ten points', () {
    final engine = GameEngine(random: math.Random(9))..startClassic();
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 1,
      items: const [-1],
    );
    final result = engine.place(0, 4, 4);
    expect(result.scoreDelta, 10);
    expect(engine.score, 10);
    expect(engine.combo, 0);
  });

  test('simultaneous row and column clears award multi-line combo score', () {
    final engine = GameEngine(random: math.Random(10))..startClassic();
    for (var i = 0; i < 8; i++) {
      engine.board[2][i] = 1;
      engine.board[i][2] = 1;
    }
    engine.board[2][2] = -1;
    engine.tray[0] = TrayPiece(
      cells: const [math.Point(0, 0)],
      color: 2,
      items: const [-1],
    );
    final result = engine.place(0, 2, 2);
    expect(result.clearedLines, 2);
    expect(result.celebration, 'AMAZING!');
    expect(result.clearBonus, 300);
    expect(engine.score, 310);
  });

  test('classic starts empty with three tray pieces', () {
    final engine = GameEngine(random: math.Random(11))..startClassic();
    expect(
      engine.board.every((row) => row.every((cell) => cell == -1)),
      isTrue,
    );
    expect(engine.tray, hasLength(3));
    expect(engine.tray.every((piece) => piece.cells.isNotEmpty), isTrue);
    expect(engine.hasMove(), isTrue);
  });

  test('level completion unlocks the next level and does not double rewards',
      () {
    final first = completeAdventureLevel(
      level: 1,
      unlockedLevel: 1,
      completedLevels: {},
      adventureRewards: 0,
      reward: 3,
    );
    expect(first.unlockedLevel, 2);
    expect(first.completedLevels, {1});
    expect(first.adventureRewards, 3);
    expect(first.firstCompletion, isTrue);

    final replay = completeAdventureLevel(
      level: 1,
      unlockedLevel: first.unlockedLevel,
      completedLevels: first.completedLevels,
      adventureRewards: first.adventureRewards,
      reward: 3,
    );
    expect(replay.unlockedLevel, 2);
    expect(replay.adventureRewards, 3);
    expect(replay.lastReward, 0);
    expect(replay.firstCompletion, isFalse);

    final finale = completeAdventureLevel(
      level: 30,
      unlockedLevel: 30,
      completedLevels: {for (var i = 1; i <= 29; i++) i},
      adventureRewards: 90,
      reward: 9,
    );
    expect(finale.unlockedLevel, 31);
    expect(finale.completedLevels.contains(30), isTrue);
  });

  test('later adventure levels keep distinct objectives and rewards', () {
    final early = adventureLevel(2);
    final mid = adventureLevel(18);
    final late = adventureLevel(29);
    expect(early.seeds, isNot(equals(adventureLevel(3).seeds)));
    expect(mid.objectives, isNot(equals(late.objectives)));
    expect(late.reward, greaterThan(early.reward));
  });

  test('progress store persists unlocks, rewards and audio settings', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    await store.load();
    await store.saveBest(420);
    await store.saveAdventure(
      unlockedLevel: 4,
      completedLevels: {1, 2, 3},
      adventureRewards: 9,
    );
    await store.saveAudio(
      musicEnabled: false,
      effectsEnabled: true,
      voiceEnabled: false,
    );
    final snapshot = await store.load();
    expect(snapshot.best, 420);
    expect(snapshot.unlockedLevel, 4);
    expect(snapshot.completedLevels, {1, 2, 3});
    expect(snapshot.adventureRewards, 9);
    expect(snapshot.musicEnabled, isFalse);
    expect(snapshot.effectsEnabled, isTrue);
    expect(snapshot.voiceEnabled, isFalse);
  });
}
