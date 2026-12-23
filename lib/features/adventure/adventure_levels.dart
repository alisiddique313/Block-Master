import 'dart:math' as math;

import '../collectibles/collectible.dart';
import 'adventure_level.dart';

const adventureLevelCount = 30;

List<int> collectibleIdsForLevel(int level) {
  final count = level < 8 ? 2 : 3;
  final start = (level - 1) % collectibles.length;
  return [
    for (var i = 0; i < count; i++) (start + i) % collectibles.length,
  ];
}

List<int> _objectivesFor(int level, int count) {
  final base = 10 + level ~/ 2;
  return [
    for (var i = 0; i < count; i++) base + i * 2,
  ];
}

AdventureLevel adventureLevel(int number) {
  final level = number.clamp(1, adventureLevelCount);
  final collectibleIds = collectibleIdsForLevel(level);
  return AdventureLevel(
    number: level,
    collectibleIds: collectibleIds,
    objectives: _objectivesFor(level, collectibleIds.length),
    seeds: level == 1
        ? _levelOneSeeds(collectibleIds)
        : _seedsFor(level, collectibleIds),
    reward: 3 + (level ~/ 5),
  );
}

List<BoardSeed> _levelOneSeeds(List<int> collectibleIds) {
  final first = collectibleIds[0];
  final second = collectibleIds[1 % collectibleIds.length];
  return <BoardSeed>[
    BoardSeed(row: 0, col: 1, color: 4, relic: first),
    BoardSeed(row: 0, col: 5, color: 1, relic: second),
    BoardSeed(row: 1, col: 3, color: 2, relic: first),
    BoardSeed(row: 2, col: 6, color: 0, relic: -1),
    BoardSeed(row: 3, col: 1, color: 5, relic: -1),
    BoardSeed(row: 4, col: 4, color: 3, relic: second),
    BoardSeed(row: 5, col: 0, color: 2, relic: first),
    BoardSeed(row: 6, col: 6, color: 4, relic: second),
    BoardSeed(row: 7, col: 2, color: 1, relic: -1),
  ];
}

List<BoardSeed> _seedsFor(int level, List<int> collectibleIds) {
  final random = math.Random(level * 7919);
  final occupied = <int>{};
  final seeds = <BoardSeed>[];
  final fillCount = (10 + level ~/ 2).clamp(12, 22);
  var attempts = 0;
  while (seeds.length < fillCount && attempts < 240) {
    attempts++;
    final row = random.nextInt(8);
    final col = random.nextInt(8);
    final key = row * 8 + col;
    if (!occupied.add(key)) continue;
    if (_wouldFillLine(occupied, row, col)) {
      occupied.remove(key);
      continue;
    }
    final relic = seeds.length.isEven
        ? collectibleIds[seeds.length % collectibleIds.length]
        : (seeds.length % 3 == 0
            ? collectibleIds[seeds.length % collectibleIds.length]
            : -1);
    seeds.add(
      BoardSeed(
        row: row,
        col: col,
        color: random.nextInt(6),
        relic: relic,
      ),
    );
  }
  return seeds;
}

bool _wouldFillLine(Set<int> occupied, int row, int col) {
  var rowCount = 0;
  var colCount = 0;
  for (var i = 0; i < 8; i++) {
    if (occupied.contains(row * 8 + i)) rowCount++;
    if (occupied.contains(i * 8 + col)) colCount++;
  }
  return rowCount >= 8 || colCount >= 8;
}

bool adventureLayoutsAreUnique() {
  final signatures = <String>{};
  for (var level = 1; level <= adventureLevelCount; level++) {
    final signature = adventureLevel(level)
        .seeds
        .map((seed) => '${seed.row}:${seed.col}:${seed.color}:${seed.relic}')
        .join('|');
    if (!signatures.add(signature)) return false;
  }
  return true;
}
