import 'package:shared_preferences/shared_preferences.dart';

import '../adventure/adventure_levels.dart';

class AdventureCompletionResult {
  const AdventureCompletionResult({
    required this.unlockedLevel,
    required this.completedLevels,
    required this.adventureRewards,
    required this.lastReward,
    required this.firstCompletion,
  });

  final int unlockedLevel;
  final Set<int> completedLevels;
  final int adventureRewards;
  final int lastReward;
  final bool firstCompletion;
}

AdventureCompletionResult completeAdventureLevel({
  required int level,
  required int unlockedLevel,
  required Set<int> completedLevels,
  required int adventureRewards,
  required int reward,
}) {
  final completed = {...completedLevels};
  final firstCompletion = completed.add(level);
  var nextUnlocked = unlockedLevel;
  if (level >= unlockedLevel) {
    nextUnlocked = (level + 1).clamp(1, adventureLevelCount + 1);
  }
  final lastReward = firstCompletion ? reward : 0;
  return AdventureCompletionResult(
    unlockedLevel: nextUnlocked,
    completedLevels: completed,
    adventureRewards: adventureRewards + lastReward,
    lastReward: lastReward,
    firstCompletion: firstCompletion,
  );
}

class ProgressSnapshot {
  const ProgressSnapshot({
    required this.best,
    required this.scores,
    required this.unlockedLevel,
    required this.completedLevels,
    required this.adventureRewards,
    required this.voiceEnabled,
    required this.effectsEnabled,
    required this.musicEnabled,
  });

  final int best;
  final List<int> scores;
  final int unlockedLevel;
  final Set<int> completedLevels;
  final int adventureRewards;
  final bool voiceEnabled;
  final bool effectsEnabled;
  final bool musicEnabled;
}

class ProgressStore {
  SharedPreferences? _prefs;

  Future<ProgressSnapshot> load() async {
    _prefs = await SharedPreferences.getInstance();
    return ProgressSnapshot(
      best: _prefs?.getInt('best') ?? 0,
      scores: _prefs?.getStringList('scores')?.map(int.parse).toList() ?? [],
      unlockedLevel: _prefs?.getInt('unlockedLevel') ?? 1,
      completedLevels: (_prefs?.getStringList('completedLevels') ?? [])
          .map(int.parse)
          .toSet(),
      adventureRewards: _prefs?.getInt('adventureRewards') ?? 0,
      voiceEnabled: _prefs?.getBool('voiceEnabled') ?? true,
      effectsEnabled: _prefs?.getBool('effectsEnabled') ?? true,
      musicEnabled: _prefs?.getBool('musicEnabled') ?? true,
    );
  }

  Future<SharedPreferences> _ensure() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> saveBest(int best) async {
    final prefs = await _ensure();
    await prefs.setInt('best', best);
  }

  Future<void> saveScores(List<int> scores) async {
    final prefs = await _ensure();
    await prefs.setStringList(
        'scores', scores.map((score) => '$score').toList());
  }

  Future<void> saveAdventure({
    required int unlockedLevel,
    required Set<int> completedLevels,
    required int adventureRewards,
  }) async {
    final prefs = await _ensure();
    await prefs.setInt('unlockedLevel', unlockedLevel);
    await prefs.setStringList(
      'completedLevels',
      completedLevels.map((level) => '$level').toList(),
    );
    await prefs.setInt('adventureRewards', adventureRewards);
  }

  Future<void> saveAudio({
    required bool musicEnabled,
    required bool effectsEnabled,
    required bool voiceEnabled,
  }) async {
    final prefs = await _ensure();
    await prefs.setBool('musicEnabled', musicEnabled);
    await prefs.setBool('effectsEnabled', effectsEnabled);
    await prefs.setBool('voiceEnabled', voiceEnabled);
  }
}
