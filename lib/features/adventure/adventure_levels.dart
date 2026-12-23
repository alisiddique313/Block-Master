import 'dart:math' as math;

import 'adventure_level.dart';

const adventureLevelCount = 30;

const _levelOneSeeds = <BoardSeed>[
  BoardSeed(row: 0, col: 1, color: 4, relic: 0),
  BoardSeed(row: 0, col: 5, color: 1, relic: 1),
  BoardSeed(row: 1, col: 3, color: 2, relic: 2),
  BoardSeed(row: 2, col: 6, color: 0, relic: -1),
  BoardSeed(row: 3, col: 1, color: 5, relic: -1),
  BoardSeed(row: 4, col: 4, color: 3, relic: 0),
  BoardSeed(row: 5, col: 0, color: 2, relic: 1),
  BoardSeed(row: 6, col: 6, color: 4, relic: 2),
  BoardSeed(row: 7, col: 2, color: 1, relic: -1),
];

AdventureLevel adventureLevel(int number) {
  final level = number.clamp(1, adventureLevelCount);
  if (level == 1) {
    return const AdventureLevel(
      number: 1,
      objectives: [5, 5, 5],
      seeds: _levelOneSeeds,
      reward: 3,
    );
  }
  return AdventureLevel(
    number: level,
    objectives: _objectivesFor(level),
    seeds: _seedsFor(level),
    reward: 3 + (level ~/ 5),
  );
}

List<int> _objectivesFor(int level) {
  if (level <= 8) return const [5, 5, 5];
  if (level <= 16) {
    return [5, 5, 5 + (level % 2)];
  }
  if (level <= 24) {
    return [5 + (level % 2), 5, 6];
  }
  return [6, 6, 6];
}

List<BoardSeed> _seedsFor(int level) {
  final random = math.Random(level * 7919);
  final occupied = <int>{};
  final seeds = <BoardSeed>[];
  final fillCount = (7 + level ~/ 2).clamp(8, 18);
  final relicCycle = <int>[0, 1, 2, -1, 0, 1, 2, -1, 0];
  var attempts = 0;
  while (seeds.length < fillCount && attempts < 200) {
    attempts++;
    final row = random.nextInt(8);
    final col = random.nextInt(8);
    final key = row * 8 + col;
    if (!occupied.add(key)) continue;
    if (_wouldFillLine(occupied, row, col)) {
      occupied.remove(key);
      continue;
    }
    seeds.add(
      BoardSeed(
        row: row,
        col: col,
        color: random.nextInt(6),
        relic: relicCycle[seeds.length % relicCycle.length],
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
