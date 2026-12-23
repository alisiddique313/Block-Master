class BoardSeed {
  const BoardSeed({
    required this.row,
    required this.col,
    required this.color,
    required this.relic,
  });

  final int row;
  final int col;
  final int color;
  final int relic;
}

class AdventureLevel {
  const AdventureLevel({
    required this.number,
    required this.collectibleIds,
    required this.objectives,
    required this.seeds,
    required this.reward,
  });

  final int number;
  final List<int> collectibleIds;
  final List<int> objectives;
  final List<BoardSeed> seeds;
  final int reward;
}
