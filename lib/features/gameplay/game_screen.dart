// ignore_for_file: deprecated_member_use, curly_braces_in_flow_control_structures

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/block_theme.dart';
import '../../services/audio_service.dart';
import '../../widgets/block_master_logo.dart';
import '../../widgets/candy_block.dart';
import '../adventure/adventure_levels.dart';
import '../collectibles/collectible.dart';
import '../collectibles/collectible_painter.dart';
import '../progression/progress_store.dart';
import 'game_engine.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.onTheme});
  final VoidCallback? onTheme;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const n = 8;
  final GameEngine engine = GameEngine();
  final AudioService audio = AudioService();
  final ProgressStore progress = ProgressStore();
  List<List<int>> get board => engine.board;
  List<List<math.Point<int>>> get pieces =>
      engine.tray.map((piece) => piece.cells).toList();
  List<int> get colors => engine.tray.map((piece) => piece.color).toList();
  List<List<int>> get pieceItems =>
      engine.tray.map((piece) => piece.items).toList();
  List<List<int>> get collectibles => engine.relics;
  List<int> get collected => engine.collected;
  int get score => engine.score;
  int get combo => engine.combo;
  bool get adventure => engine.adventure;
  int get level => engine.level;
  List<int> scores = [];
  int best = 0, tab = 0;
  bool paused = false, over = false;
  bool started = false, choosingLevels = false;
  int unlockedLevel = 1;
  int? selected;
  double boardCellUnit = 18;
  bool get effectsEnabled => audio.effectsEnabled;
  int _sessionId = 0;
  int _scorePopup = 0;
  final List<Timer> _timers = [];
  Set<int> _blastCells = {};
  Set<int> previewRows = {};
  Set<int> previewCols = {};
  Set<int> _clearingCells = {};
  Map<int, int> _shrinkingCollectibles = {};
  Set<int> _justPlacedCells = {};
  int _placementAnimationId = 0;
  int _blastShakeId = 0;
  int _celebrationId = 0;
  String _celebrationLabel = '';
  int _celebrationBonus = 0;
  bool _hasPlacedAnyBlock = false;
  int? _activeDragIndex;
  Offset _dragGrabOffset = Offset.zero;
  Offset _dragPointerGlobal = Offset.zero;
  OverlayEntry? _dragOverlay;
  Set<int> completedLevels = {};
  int adventureRewards = 0;
  int _lastLevelReward = 0;
  int? previewRow, previewCol, previewIndex;
  final GlobalKey boardKey = GlobalKey();
  final GlobalKey _gameStackKey = GlobalKey();
  final List<GlobalKey> _objectiveKeys = List.generate(3, (_) => GlobalKey());
  final List<_GemFlight> _gemFlights = [];
  final List<GlobalKey> _boardGeometryKeys =
      List.generate(3, (_) => GlobalKey());
  final List<GlobalKey> _trayPieceKeys = List.generate(3, (_) => GlobalKey());
  bool get isDark => true;
  Color get panel => navyPanel;
  Color get muted => mutedText;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final snapshot = await progress.load();
    best = snapshot.best;
    scores = snapshot.scores;
    unlockedLevel = snapshot.unlockedLevel;
    completedLevels = snapshot.completedLevels;
    adventureRewards = snapshot.adventureRewards;
    audio.effectsEnabled = snapshot.effectsEnabled;
    await audio.init();
    if (mounted) setState(() {});
  }

  void _saveAudioSettings() {
    progress.saveAudio(
      musicEnabled: false,
      effectsEnabled: audio.effectsEnabled,
      voiceEnabled: false,
    );
  }

  void _beep() {
    HapticFeedback.selectionClick();
    audio.playDrop();
  }

  void _playPlaceAudio(PlaceResult result) {
    if (result.clearedLines > 0) {
      HapticFeedback.mediumImpact();
      audio.playBlast();
    }
  }

  void _cancelTimers() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _later(Duration duration, VoidCallback callback) {
    late final Timer timer;
    timer = Timer(duration, () {
      _timers.remove(timer);
      callback();
    });
    _timers.add(timer);
  }

  void _clearTransientState() {
    _cancelTimers();
    _dragOverlay?.remove();
    _dragOverlay = null;
    _activeDragIndex = null;
    selected = null;
    previewRow = null;
    previewCol = null;
    previewIndex = null;
    previewRows.clear();
    previewCols.clear();
    _clearingCells.clear();
    _shrinkingCollectibles.clear();
    _justPlacedCells.clear();
    _blastCells.clear();
    _gemFlights.clear();
    _celebrationLabel = '';
    _celebrationBonus = 0;
    _scorePopup = 0;
    _blastShakeId = 0;
    paused = false;
    over = false;
  }

  void _spawnGemFlights(List<({int item, int cell})> pickups) {
    if (!mounted || !adventure || pickups.isEmpty) return;
    final session = _sessionId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _sessionId != session) return;
      final root =
          _gameStackKey.currentContext?.findRenderObject() as RenderBox?;
      final boardBox =
          boardKey.currentContext?.findRenderObject() as RenderBox?;
      if (root == null || boardBox == null) return;
      final rootOrigin = root.localToGlobal(Offset.zero);
      final boardOrigin = boardBox.localToGlobal(Offset.zero);
      final stride = boardCellUnit + _boardSpacing;
      final flights = <_GemFlight>[];
      for (final pickup in pickups) {
        final slot = engine.activeCollectibles.indexOf(pickup.item);
        if (slot < 0) continue;
        final objectiveBox = _objectiveKeys[slot]
            .currentContext
            ?.findRenderObject() as RenderBox?;
        if (objectiveBox == null) continue;
        final row = pickup.cell ~/ n;
        final col = pickup.cell % n;
        final fromGlobal = boardOrigin +
            Offset(col * stride + boardCellUnit / 2,
                row * stride + boardCellUnit / 2);
        final toGlobal =
            objectiveBox.localToGlobal(objectiveBox.size.center(Offset.zero));
        flights.add(_GemFlight(
          id: '${_placementAnimationId}_${pickup.cell}_${pickup.item}_${_gemFlights.length}',
          item: pickup.item,
          from: fromGlobal - rootOrigin,
          to: toGlobal - rootOrigin,
        ));
      }
      if (flights.isNotEmpty && _sessionId == session) {
        setState(() => _gemFlights.addAll(flights));
      }
    });
  }

  void _removeGemFlight(String id) {
    if (!mounted) return;
    setState(() => _gemFlights.removeWhere((flight) => flight.id == id));
  }

  bool get _objectivesComplete => engine.objectivesComplete;
  void _showAudioSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: navyDeep,
      builder: (sheetContext) => StatefulBuilder(
          builder: (context, refresh) => SafeArea(
                child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('AUDIO SETTINGS',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                      SwitchListTile(
                          title: const Text('Sound effects'),
                          subtitle:
                              const Text('Block drop and line blast sounds'),
                          value: effectsEnabled,
                          onChanged: (v) {
                            setState(() {
                              audio.effectsEnabled = v;
                            });
                            _saveAudioSettings();
                            refresh(() {});
                          }),
                    ])),
              )),
    );
  }

  void _exitToMenu() {
    _sessionId++;
    setState(() {
      _clearTransientState();
      started = false;
      choosingLevels = adventure;
      tab = 0;
    });
  }

  void _restart({bool adventureMode = false, int adventureLevel = 1}) {
    _sessionId++;
    setState(() {
      _clearTransientState();
      if (adventureMode) {
        engine.startAdventure(adventureLevel.clamp(1, adventureLevelCount));
      } else {
        engine.startClassic();
      }
      started = true;
      choosingLevels = false;
      _hasPlacedAnyBlock = false;
      tab = 0;
    });
    _beep();
  }

  bool _fits(List<math.Point<int>> shape, int row, int col) =>
      engine.fits(shape, row, col);
  void _place(int index, int row, int col) {
    if (paused || over || index < 0 || index >= 3 || pieces[index].isEmpty)
      return;
    final session = _sessionId;
    late final PlaceResult result;
    setState(() {
      result = engine.place(index, row, col);
      if (!result.placed) return;
      _justPlacedCells = result.placedCells;
      _hasPlacedAnyBlock = true;
      _placementAnimationId++;
      selected = null;
      _scorePopup = result.scoreDelta;
      if (result.clearedLines > 0) {
        _celebrationBonus = result.clearBonus;
        _celebrationLabel = result.celebration;
        _celebrationId++;
        _blastShakeId++;
        _clearingCells = result.clearedCells;
        _blastCells = result.clearedCells;
        _shrinkingCollectibles = {
          for (final pickup in result.pickups) pickup.cell: pickup.item,
        };
      } else {
        _clearingCells.clear();
        _blastCells.clear();
        _shrinkingCollectibles.clear();
      }
      if (score > best) {
        best = score;
        progress.saveBest(best);
      }
      if (result.gameOver) _finish(result.adventureComplete);
    });
    if (!result.placed) return;
    if (result.pickups.isNotEmpty) {
      _later(const Duration(milliseconds: 280), () {
        if (mounted && _sessionId == session) {
          _spawnGemFlights([
            for (final pickup in result.pickups)
              (item: pickup.item, cell: pickup.cell),
          ]);
          setState(() => _shrinkingCollectibles.clear());
        }
      });
    }
    _later(const Duration(milliseconds: 430), () {
      if (mounted && _sessionId == session)
        setState(() => _justPlacedCells.clear());
    });
    _later(const Duration(milliseconds: 900), () {
      if (mounted && _sessionId == session) setState(() => _scorePopup = 0);
    });
    if (result.clearedLines > 0) {
      final activeCelebration = _celebrationId;
      _later(const Duration(milliseconds: 1100), () {
        if (mounted &&
            _sessionId == session &&
            _celebrationId == activeCelebration) {
          setState(() => _celebrationLabel = '');
        }
      });
    }
    if (result.clearedCells.isNotEmpty) {
      _later(const Duration(milliseconds: 420), () {
        if (mounted && _sessionId == session) {
          setState(() {
            _clearingCells.clear();
            _blastCells.clear();
          });
        }
      });
    }
    _beep();
    _playPlaceAudio(result);
  }

  void _finish(bool adventureComplete) {
    over = true;
    if (adventure && adventureComplete) {
      final update = completeAdventureLevel(
        level: level,
        unlockedLevel: unlockedLevel,
        completedLevels: completedLevels,
        adventureRewards: adventureRewards,
        reward: adventureLevel(level).reward,
      );
      unlockedLevel = update.unlockedLevel;
      completedLevels = update.completedLevels;
      adventureRewards = update.adventureRewards;
      _lastLevelReward = update.lastReward;
      progress.saveAdventure(
        unlockedLevel: unlockedLevel,
        completedLevels: completedLevels,
        adventureRewards: adventureRewards,
      );
    }
    scores.add(score);
    scores.sort((a, b) => b.compareTo(a));
    if (scores.length > 10) scores = scores.take(10).toList();
    progress.saveScores(scores);
  }

  Widget _header() => Row(children: [
        if (started)
          IconButton(
            onPressed: _exitToMenu,
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 22),
          )
        else
          IconButton(
            tooltip: 'How to play',
            onPressed: _showHowToPlay,
            icon: const Icon(Icons.help_outline_rounded, color: Colors.white),
          ),
        if (!started)
          const Expanded(
              child: Text('BLOCK MASTER',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.25,
                      fontSize: 16,
                      color: Colors.white)))
        else
          const Spacer(),
        IconButton(
            tooltip: 'Audio settings',
            onPressed: _showAudioSettings,
            icon: const Icon(Icons.settings_outlined,
                color: Colors.white, size: 26)),
      ]);

  void _showHowToPlay() {
    showModalBottomSheet<void>(
        context: context,
        backgroundColor: navyDeep,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (context) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                          child: Container(
                              width: 42,
                              height: 4,
                              decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(4)))),
                      const SizedBox(height: 20),
                      const Text('HOW TO PLAY',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1)),
                      const SizedBox(height: 16),
                      _instructionRow(Icons.touch_app_rounded, 'PICK A BLOCK',
                          'Touch and hold a shape from the tray.'),
                      _instructionRow(Icons.open_with_rounded, 'PLACE IT',
                          'Drag it onto the board.'),
                      _instructionRow(Icons.bolt_rounded, 'CLEAR LINES',
                          'Complete a full row or column to blast it away.'),
                      _instructionRow(Icons.diamond_rounded, 'COLLECT GEMS',
                          'In Adventure, collect Ruby, Sapphire and Obsidian.'),
                      const SizedBox(height: 16),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('LET’S PLAY'))),
                    ]))));
  }

  Widget _instructionRow(IconData icon, String title, String detail) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: Colors.white)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  letterSpacing: .6)),
          const SizedBox(height: 3),
          Text(detail,
              style: const TextStyle(color: Color(0xFFADB5CA), fontSize: 11))
        ])),
      ]));

  Widget _objectiveHud() => Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 2),
        child: Row(
            children: List.generate(
                engine.objectives.length,
                (item) => Expanded(
                      child: Center(child: _objectiveCard(item)),
                    ))),
      );

  Widget _objectiveCard(int slot) {
    final remaining = engine.remaining(slot);
    final item = engine.activeCollectibles[slot];
    final definition = collectibleAt(item);
    return SizedBox(
      width: 72,
      child: Column(
        key: _objectiveKeys[slot],
        mainAxisSize: MainAxisSize.min,
        children: [
          _collectibleToken(item, 26),
          const SizedBox(height: 2),
          AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Text('$remaining',
                  key: ValueKey<String>('objective-remaining-$slot-$remaining'),
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white))),
          Text(definition.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 8,
                  letterSpacing: .3,
                  color: definition.color,
                  fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  String _collectibleName(int slot) =>
      collectibleAt(engine.activeCollectibles[slot]).name;

  Widget _collectibleToken(int item, double size) =>
      CollectibleToken(item: item, size: size);

  Widget _stats() => Column(children: [
        if (!adventure)
          AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text('$score',
                  key: ValueKey('score-$score'),
                  style: const TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1))),
        if (!adventure) const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _stat('SCORE', '$score', Icons.bolt_rounded, Colors.white),
            const SizedBox(width: 18),
            _stat('BEST', '$best', Icons.emoji_events_rounded,
                const Color(0xFFFFD15A)),
            const SizedBox(width: 18),
            _stat('COMBO', 'x$combo', Icons.local_fire_department_rounded,
                const Color(0xFFFF8A7A)),
          ]),
        ),
      ]);
  Widget _stat(String label, String value, IconData icon, Color color) =>
      Column(children: [
        Text(label,
            style: TextStyle(
                fontSize: 9,
                color: color.withValues(alpha: .86),
                fontWeight: FontWeight.w900,
                letterSpacing: .8)),
        const SizedBox(height: 2),
        AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(value,
                key: ValueKey('$label-$value'),
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white))),
      ]);

  static const double _dragLift = 72;
  static const double _boardSpacing = 4;
  static const double _trayPitch = 20;

  ({Offset origin, double strideX, double strideY})? _readBoardGeometry() {
    final first =
        _boardGeometryKeys[0].currentContext?.findRenderObject() as RenderBox?;
    final nextColumn =
        _boardGeometryKeys[1].currentContext?.findRenderObject() as RenderBox?;
    final nextRow =
        _boardGeometryKeys[2].currentContext?.findRenderObject() as RenderBox?;
    if (first == null || nextColumn == null || nextRow == null) return null;
    final origin = first.localToGlobal(Offset.zero);
    final columnOrigin = nextColumn.localToGlobal(Offset.zero);
    final rowOrigin = nextRow.localToGlobal(Offset.zero);
    final strideX = columnOrigin.dx - origin.dx;
    final strideY = rowOrigin.dy - origin.dy;
    if (strideX <= 0 || strideY <= 0) return null;
    return (origin: origin, strideX: strideX, strideY: strideY);
  }

  void _updateDragPreviewFromPointer(int index, Offset pointerGlobal) {
    if (index < 0 || index >= pieces.length) return;
    final geometry = _readBoardGeometry();
    if (geometry == null) return;

    // Use the measured global positions of real board cells. GridView can
    // apply layout padding/rounding, so deriving cell coordinates from the
    // outer board size can shift a drop by one or more cells.
    // Match the visible lifted drag preview exactly. The block is rendered
    // above the finger, so its board origin must use the same vertical lift;
    // otherwise the preview and the final snapped cells disagree.
    final pieceOrigin =
        pointerGlobal - _dragGrabOffset - const Offset(0, _dragLift);
    final row =
        ((pieceOrigin.dy - geometry.origin.dy) / geometry.strideY).round();
    final col =
        ((pieceOrigin.dx - geometry.origin.dx) / geometry.strideX).round();
    final shape = pieces[index];
    final valid = _fits(shape, row, col);
    final rows = <int>{}, cols = <int>{};
    if (valid) {
      final simulated = List.generate(n, (r) => List<int>.of(board[r]));
      for (final p in shape) {
        simulated[row + p.y][col + p.x] = colors[index];
      }
      for (var r = 0; r < n; r++) {
        if (simulated[r].every((v) => v >= 0)) rows.add(r);
      }
      for (var c = 0; c < n; c++) {
        if (List.generate(n, (r) => simulated[r][c]).every((v) => v >= 0)) {
          cols.add(c);
        }
      }
    }
    if (previewRow == (valid ? row : null) &&
        previewCol == (valid ? col : null) &&
        previewIndex == (valid ? index : null) &&
        previewRows.length == rows.length &&
        previewRows.containsAll(rows) &&
        previewCols.length == cols.length &&
        previewCols.containsAll(cols)) {
      return;
    }
    if (!mounted) return;
    setState(() {
      previewRow = valid ? row : null;
      previewCol = valid ? col : null;
      previewIndex = valid ? index : null;
      previewRows = rows;
      previewCols = cols;
    });
  }

  void _startPieceDrag(int index, DragStartDetails details) {
    if (paused ||
        over ||
        index < 0 ||
        index >= pieces.length ||
        pieces[index].isEmpty) {
      return;
    }
    // Measure the pointer against the actual rendered piece, not the
    // surrounding tray/padding. This keeps the exact grabbed cell under the
    // finger when the piece is moved onto the board.
    final trayRender =
        _trayPieceKeys[index].currentContext?.findRenderObject() as RenderBox?;
    final trayLocal =
        trayRender?.globalToLocal(details.globalPosition) ?? Offset.zero;
    const trayPitch = _trayPitch;
    final geometry = _readBoardGeometry();
    final scaleX =
        (geometry?.strideX ?? (boardCellUnit + _boardSpacing)) / trayPitch;
    final scaleY =
        (geometry?.strideY ?? (boardCellUnit + _boardSpacing)) / trayPitch;
    _dragGrabOffset = Offset(
      trayLocal.dx.clamp(0.0, double.infinity).toDouble() * scaleX,
      trayLocal.dy.clamp(0.0, double.infinity).toDouble() * scaleY,
    );
    _dragPointerGlobal = details.globalPosition;
    _activeDragIndex = index;
    setState(() => selected = index);
    _dragOverlay?.remove();
    _dragOverlay = OverlayEntry(
      builder: (overlayContext) => Positioned(
        left: _dragPointerGlobal.dx - _dragGrabOffset.dx,
        top: _dragPointerGlobal.dy - _dragGrabOffset.dy - _dragLift,
        child: IgnorePointer(
          child: Material(
            color: Colors.transparent,
            child: _piece(pieces[index], palette[colors[index]],
                boardCellUnit + _boardSpacing,
                items: pieceItems[index]),
          ),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_dragOverlay!);
    final boardContext = boardKey.currentContext;
    final render = boardContext?.findRenderObject() as RenderBox?;
    if (render != null) {
      _updateDragPreviewFromPointer(index, details.globalPosition);
    }
  }

  void _movePieceDrag(int index, DragUpdateDetails details) {
    if (_activeDragIndex != index) return;
    _dragPointerGlobal = details.globalPosition;
    _dragOverlay?.markNeedsBuild();
    _updateDragPreviewFromPointer(index, details.globalPosition);
  }

  void _placeSelectedAt(Offset localPosition) {
    final index = selected;
    if (index == null || paused || over) return;
    final stride = boardCellUnit + _boardSpacing;
    final row = (localPosition.dy / stride).floor();
    final col = (localPosition.dx / stride).floor();
    _place(index, row, col);
  }

  void _finishPieceDrag(int index, {Offset? pointerGlobal}) {
    if (_activeDragIndex != index) return;
    if (pointerGlobal != null) _dragPointerGlobal = pointerGlobal;
    _updateDragPreviewFromPointer(index, _dragPointerGlobal);
    final row = previewRow;
    final col = previewCol;
    _clearPieceDrag();
    if (row != null && col != null) _place(index, row, col);
  }

  void _clearPieceDrag() {
    _dragOverlay?.remove();
    _dragOverlay = null;
    _activeDragIndex = null;
    if (!mounted) return;
    setState(() {
      selected = null;
      previewRow = null;
      previewCol = null;
      previewIndex = null;
      previewRows.clear();
      previewCols.clear();
    });
  }

  Widget _board() => LayoutBuilder(builder: (context, box) {
        final side =
            box.maxWidth < box.maxHeight ? box.maxWidth : box.maxHeight;
        boardCellUnit = (side - (n - 1) * _boardSpacing) / n;
        return Center(
          child: TweenAnimationBuilder<double>(
            key: ValueKey('board-blast-shake-$_blastShakeId'),
            tween: Tween<double>(begin: 0, end: _blastShakeId == 0 ? 0 : 1),
            duration: const Duration(milliseconds: 360),
            builder: (context, progress, child) => Transform.translate(
              offset: Offset(
                math.sin(progress * math.pi * 8) * (1 - progress) * 5,
                math.cos(progress * math.pi * 8) * (1 - progress) * 3,
              ),
              child: child,
            ),
            child: SizedBox(
              key: boardKey,
              width: side,
              height: side,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => _placeSelectedAt(details.localPosition),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          decoration:
                              const BoxDecoration(color: Colors.transparent),
                        ),
                      ),
                    ),
                    GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 8,
                        crossAxisSpacing: _boardSpacing,
                        mainAxisSpacing: _boardSpacing,
                      ),
                      itemCount: 64,
                      itemBuilder: (context, index) {
                        final row = index ~/ 8, col = index % 8;
                        final value = board[row][col];
                        final item = collectibles[row][col];
                        final shape = previewIndex == null
                            ? <math.Point<int>>[]
                            : pieces[previewIndex!];
                        final isPreview = previewRow != null &&
                            previewCol != null &&
                            previewIndex != null &&
                            shape.any((p) =>
                                previewRow! + p.y == row &&
                                previewCol! + p.x == col);
                        final isClearPreview = previewRows.contains(row) ||
                            previewCols.contains(col);
                        final Color cellColor;
                        if (_clearingCells.contains(index)) {
                          cellColor = const Color(0xFFFFC45C);
                        } else if (value >= 0) {
                          cellColor = adventure && item >= 0
                              ? stoneGray
                              : palette[value];
                        } else if (isClearPreview) {
                          cellColor =
                              const Color(0xFFFFC45C).withValues(alpha: .42);
                        } else if (isPreview) {
                          cellColor = palette[colors[previewIndex!]]
                              .withValues(alpha: .34);
                        } else {
                          cellColor = navyEmpty;
                        }
                        final geometryKey = index == 0
                            ? _boardGeometryKeys[0]
                            : (index == 1
                                ? _boardGeometryKeys[1]
                                : (index == 8 ? _boardGeometryKeys[2] : null));
                        final cellWidget = AnimatedContainer(
                          key: ValueKey('board-cell-${row * n + col}'),
                          duration: const Duration(milliseconds: 100),
                          curve: Curves.easeOut,
                          decoration: BoxDecoration(
                            color: cellColor,
                            borderRadius: BorderRadius.circular(8),
                            border: isClearPreview
                                ? Border.all(
                                    color: const Color(0xFFFFC45C), width: 1.5)
                                : null,
                            boxShadow: _clearingCells.contains(index)
                                ? const [
                                    BoxShadow(
                                        color: Color(0xFFFFC45C),
                                        blurRadius: 17,
                                        spreadRadius: 2)
                                  ]
                                : (value >= 0
                                    ? [
                                        BoxShadow(
                                          color: palette[value]
                                              .withValues(alpha: .24),
                                          blurRadius: 5,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : (isPreview
                                        ? [
                                            BoxShadow(
                                              color:
                                                  palette[colors[previewIndex!]]
                                                      .withValues(alpha: .16),
                                              blurRadius: 4,
                                            ),
                                          ]
                                        : const [])),
                          ),
                          child: _shrinkingCollectibles.containsKey(index)
                              ? Center(
                                  child: ShrinkingCollectible(
                                    key: ValueKey(
                                        'shrink-collectible-$_placementAnimationId-$index'),
                                    item: _shrinkingCollectibles[index]!,
                                    size: boardCellUnit * .62,
                                  ),
                                )
                              : _clearingCells.contains(index)
                                  ? TweenAnimationBuilder<double>(
                                      key: ValueKey(
                                          'blast-cell-$_placementAnimationId-$index'),
                                      tween: Tween<double>(begin: 1, end: .12),
                                      duration:
                                          const Duration(milliseconds: 320),
                                      curve: Curves.easeInCubic,
                                      builder: (context, scale, child) =>
                                          Opacity(
                                        opacity: scale.clamp(0.0, 1.0),
                                        child: Transform.scale(
                                            scale: scale, child: child),
                                      ),
                                      child: const Icon(
                                          Icons.auto_awesome_rounded,
                                          color: Color(0xFFFFF0B3),
                                          size: 21),
                                    )
                                  : (value >= 0
                                      ? CustomPaint(
                                          painter: adventure && item >= 0
                                              ? const StoneBlockPainter()
                                              : CandyBlockPainter(
                                                  color: palette[value]),
                                          child: item >= 0
                                              ? Center(
                                                  child: _collectibleBadge(
                                                    item,
                                                    boardCellUnit * .62,
                                                    animationKey: ValueKey(
                                                        'board-objective-$index-$item'),
                                                  ),
                                                )
                                              : const SizedBox.expand(),
                                        )
                                      : (isPreview && previewIndex != null
                                          ? CustomPaint(
                                              painter: CandyBlockPainter(
                                                  color: palette[
                                                          colors[previewIndex!]]
                                                      .withValues(alpha: .55)),
                                              child: const SizedBox.expand())
                                          : null)),
                        );
                        final animatedCell = _justPlacedCells.contains(index)
                            ? TweenAnimationBuilder<double>(
                                key: ValueKey(
                                    'placed-cell-$_placementAnimationId-$index'),
                                tween: Tween<double>(begin: .55, end: 1),
                                duration: const Duration(milliseconds: 360),
                                curve: Curves.elasticOut,
                                builder: (context, scale, child) =>
                                    Transform.scale(scale: scale, child: child),
                                child: cellWidget,
                              )
                            : cellWidget;
                        return KeyedSubtree(
                            key: geometryKey, child: animatedCell);
                      },
                    ),
                    if (_scorePopup > 0)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: IgnorePointer(
                          child: Text(
                            '+$_scorePopup',
                            style: const TextStyle(
                              color: Color(0xFFFFE27A),
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    if (_celebrationLabel.isNotEmpty)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Center(
                            child: TweenAnimationBuilder<double>(
                              key:
                                  ValueKey('combo-celebration-$_celebrationId'),
                              tween: Tween<double>(begin: .55, end: 1),
                              duration: const Duration(milliseconds: 760),
                              curve: Curves.elasticOut,
                              builder: (context, scale, child) => Opacity(
                                opacity: (scale * 1.15).clamp(0.0, 1.0),
                                child:
                                    Transform.scale(scale: scale, child: child),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 26, vertical: 18),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [
                                    combo >= 3
                                        ? const Color(0xFFE85A62)
                                        : const Color(0xFF4B3BCB),
                                    combo >= 2
                                        ? const Color(0xFFFFB03A)
                                        : const Color(0xFF9B54E8)
                                  ]),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: .82),
                                      width: 1.8),
                                  boxShadow: [
                                    BoxShadow(
                                        color: (combo >= 2
                                                ? const Color(0xFFFFB03A)
                                                : const Color(0xFF5F45E8))
                                            .withValues(alpha: .55),
                                        blurRadius: 32,
                                        spreadRadius: 4)
                                  ],
                                ),
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.bolt_rounded,
                                          color: Color(0xFFFFE27A), size: 36),
                                      Text('COMBO  x$combo',
                                          style: const TextStyle(
                                              color: Color(0xFFFFE27A),
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 2.4)),
                                      Text(_celebrationLabel,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: combo >= 3 ? 32 : 26,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 1.2,
                                              shadows: const [
                                                Shadow(
                                                    color: Color(0xAA130B52),
                                                    blurRadius: 8,
                                                    offset: Offset(0, 2))
                                              ])),
                                      const SizedBox(height: 3),
                                      Text('+$_celebrationBonus',
                                          style: const TextStyle(
                                              color: Color(0xFFFFE27A),
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900)),
                                    ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (previewRows.isNotEmpty || previewCols.isNotEmpty)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC45C),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            child: Text(
                              '${previewRows.isNotEmpty ? 'ROW ×${previewRows.length}' : ''}${previewRows.isNotEmpty && previewCols.isNotEmpty ? '  •  ' : ''}${previewCols.isNotEmpty ? 'COLUMN ×${previewCols.length}' : ''} CLEAR',
                              style: const TextStyle(
                                color: Color(0xFF34230A),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (_blastShakeId > 0)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey('blast-particles-$_blastShakeId'),
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 520),
                            builder: (context, progress, child) => CustomPaint(
                              painter: _BlastBurstPainter(
                                progress: progress,
                                cells: _blastCells,
                                cellSize: boardCellUnit,
                                spacing: _boardSpacing,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      });

  Widget _tray({bool compact = false}) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
        child: Column(
          children: [
            if (!compact)
              const Text('TOUCH & DRAG',
                  style: TextStyle(
                      color: Color(0xFFD5DCF5),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1)),
            if (!_hasPlacedAnyBlock) ...[
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.touch_app_rounded,
                    color: Color(0xFFFFD15A), size: 18),
                const SizedBox(width: 7),
                Flexible(
                  child: Text('Drag a block onto the glowing board',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
            ],
            const SizedBox(height: 8),
            Row(
              children: List.generate(
                3,
                (i) => Expanded(
                  child: Center(
                    child: pieces.length <= i || pieces[i].isEmpty
                        ? const SizedBox(height: 64)
                        : Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (event) => _startPieceDrag(
                              i,
                              DragStartDetails(
                                globalPosition: event.position,
                                localPosition: event.localPosition,
                              ),
                            ),
                            onPointerMove: (event) {
                              if (_activeDragIndex == i) {
                                _movePieceDrag(
                                  i,
                                  DragUpdateDetails(
                                    globalPosition: event.position,
                                    delta: event.delta,
                                  ),
                                );
                              }
                            },
                            onPointerUp: (event) => _finishPieceDrag(i,
                                pointerGlobal: event.position),
                            onPointerCancel: (_) => _clearPieceDrag(),
                            child: GestureDetector(
                              key: ValueKey('tray-piece-$i'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => selected = i),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected == i
                                        ? palette[colors[i]]
                                        : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: SizedBox(
                                  height: 72,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: KeyedSubtree(
                                      key: _trayPieceKeys[i],
                                      child: _piece(pieces[i],
                                          palette[colors[i]], _trayPitch,
                                          items: pieceItems[i]),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _collectibleBadge(
    int item,
    double size, {
    required Key animationKey,
  }) {
    return TweenAnimationBuilder<double>(
      key: animationKey,
      tween: Tween<double>(begin: .2, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.elasticOut,
      builder: (context, scale, child) => Transform.rotate(
        angle: (1 - scale) * .35,
        child: Transform.scale(scale: scale, child: child),
      ),
      child: _collectibleToken(item, size),
    );
  }

  List<Color> _sceneColors({int? forLevel}) {
    const scenes = <List<Color>>[
      [Color(0xFF3D4C9A), Color(0xFF2B3676), Color(0xFF1E2758)],
      [Color(0xFF3F6B4A), Color(0xFF2A4A38), Color(0xFF1B3326)],
      [Color(0xFF6B3F78), Color(0xFF4A2A58), Color(0xFF2C1836)],
      [Color(0xFF7A4A32), Color(0xFF543222), Color(0xFF321C14)],
      [Color(0xFF2F5F78), Color(0xFF214456), Color(0xFF142C38)],
      [Color(0xFF6A3A4A), Color(0xFF4A2836), Color(0xFF2C1620)],
    ];
    final index = ((forLevel ?? level) - 1).clamp(0, 999) % scenes.length;
    return scenes[index];
  }

  Widget _piece(List<math.Point<int>> shape, Color color, double pitch,
      {List<int>? items}) {
    final width =
        (shape.map((p) => p.x).reduce((a, b) => a > b ? a : b) + 1) * pitch;
    final height =
        (shape.map((p) => p.y).reduce((a, b) => a > b ? a : b) + 1) * pitch;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: shape
            .map((p) => Positioned(
                  left: p.x * pitch,
                  top: p.y * pitch,
                  child: Container(
                    width: pitch - _boardSpacing,
                    height: pitch - _boardSpacing,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(pitch * .2),
                    ),
                    child: CustomPaint(
                      painter: CandyBlockPainter(color: color),
                      child: (items != null &&
                              shape.indexOf(p) < items.length &&
                              items[shape.indexOf(p)] >= 0)
                          ? Center(
                              child: _collectibleBadge(
                                items[shape.indexOf(p)],
                                pitch * .72,
                                animationKey: ValueKey(
                                  'piece-objective-${shape.indexOf(p)}-${items[shape.indexOf(p)]}',
                                ),
                              ),
                            )
                          : const SizedBox.expand(),
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _actions() => Row(children: [
        Expanded(
            child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16))),
          onPressed: () =>
              _restart(adventureMode: adventure, adventureLevel: level),
          icon: const Icon(Icons.refresh),
          label: const Text('RESTART'),
        )),
        const SizedBox(width: 10),
        Expanded(
            child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFB03A),
              foregroundColor: const Color(0xFF3A2208),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16))),
          onPressed: () => setState(() => paused = !paused),
          icon: const Icon(Icons.pause),
          label: const Text('PAUSE'),
        )),
      ]);
  Widget _overlay() {
    final adventureVictory = over && adventure && _objectivesComplete;
    final scene = adventureVictory
        ? _sceneColors(forLevel: (level + 1).clamp(1, adventureLevelCount))
        : (over
            ? const [Color(0xFF3A2148), Color(0xFF241433), Color(0xFF120A1C)]
            : const [navyDeep, navyInk, Color(0xFF1A2148)]);
    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: scene,
                ),
              ),
              child: const SizedBox.expand(),
            ),
            Positioned.fill(
              child: ColoredBox(
                  color: Colors.black.withValues(
                      alpha: adventureVictory ? .18 : (over ? .28 : .62))),
            ),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: .78, end: 1),
                duration: const Duration(milliseconds: 650),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(23),
                  constraints: const BoxConstraints(maxWidth: 360),
                  decoration: BoxDecoration(
                    gradient: adventureVictory
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                                Color(0xFF8C542C),
                                Color(0xFF633719),
                                Color(0xFF3D2118)
                              ])
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [navyPanel, navyDeep]),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: adventureVictory
                          ? const Color(0xFFFFD779)
                          : palette[0].withValues(alpha: .45),
                      width: adventureVictory ? 3 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (adventureVictory
                                ? const Color(0xFFFFB547)
                                : Colors.black)
                            .withValues(alpha: .25),
                        blurRadius: 34,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (adventureVictory) ...[
                          Container(
                            width: 88,
                            height: 88,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Color(0xFFFFE28A), Color(0xFFFF9F43)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x66FFB547),
                                  blurRadius: 24,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.emoji_events_rounded,
                                color: Color(0xFF633B0B), size: 52),
                          ),
                          const SizedBox(height: 14),
                          Text('LEVEL $level CLEARED!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 23,
                                letterSpacing: .7,
                              )),
                          const SizedBox(height: 7),
                          Text('Amazing work! Your next challenge is unlocked.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: muted, fontSize: 12)),
                          const SizedBox(height: 15),
                          Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var star = 0; star < 3; star++)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5),
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween<double>(begin: .1, end: 1),
                                      duration: Duration(
                                          milliseconds: 500 + star * 180),
                                      curve: Curves.elasticOut,
                                      builder: (context, scale, child) =>
                                          Transform.scale(
                                              scale: scale, child: child),
                                      child: const Icon(Icons.star_rounded,
                                          color: Color(0xFFFFD45F),
                                          size: 43,
                                          shadows: [
                                            Shadow(
                                                color: Color(0xAAFFB52E),
                                                blurRadius: 13)
                                          ]),
                                    ),
                                  ),
                              ]),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (var slot = 0;
                                  slot < engine.objectives.length;
                                  slot++)
                                _victoryMedal(slot, collected[slot]),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFB547)
                                  .withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '+$_lastLevelReward REWARDS  •  $score POINTS',
                              style: const TextStyle(
                                color: Color(0xFFFFC45C),
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ] else if (over) ...[
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFF8A8A), Color(0xFFE85A62)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: palette[0].withValues(alpha: .45),
                                  blurRadius: 22,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.flag_rounded,
                                color: Colors.white, size: 40),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'GAME OVER',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 28,
                                letterSpacing: 1.4,
                                color: Colors.white),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            adventure
                                ? 'Collect the remaining stones to clear this level.'
                                : 'No more blocks can fit on the board.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                  child: _resultStat('SCORE', '$score',
                                      const Color(0xFFFFE27A))),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: _resultStat('BEST', '$best',
                                      const Color(0xFFFFB547))),
                            ],
                          ),
                          if (adventure) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (var slot = 0;
                                    slot < engine.objectives.length;
                                    slot++)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: .08),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _collectibleToken(
                                            engine.activeCollectibles[slot],
                                            16),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${engine.remaining(slot)} left',
                                          style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ] else ...[
                          const Icon(Icons.pause_circle_filled_rounded,
                              size: 58, color: Color(0xFFFFB547)),
                          const SizedBox(height: 12),
                          const Text(
                            'GAME PAUSED',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 21,
                                color: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your board is waiting.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              if (over) {
                                if (adventure && _objectivesComplete) {
                                  if (level >= adventureLevelCount) {
                                    _exitToMenu();
                                  } else {
                                    _restart(
                                        adventureMode: true,
                                        adventureLevel: level + 1);
                                  }
                                } else {
                                  _restart(
                                      adventureMode: adventure,
                                      adventureLevel: level);
                                }
                              } else {
                                setState(() => paused = false);
                              }
                            },
                            icon: Icon(over
                                ? Icons.arrow_forward_rounded
                                : Icons.play_arrow_rounded),
                            label: Text(over
                                ? (adventure && _objectivesComplete
                                    ? (level >= adventureLevelCount
                                        ? 'LEVEL MAP'
                                        : 'NEXT LEVEL')
                                    : 'PLAY AGAIN')
                                : 'RESUME'),
                          ),
                        ),
                        if (over)
                          TextButton(
                            onPressed: _exitToMenu,
                            child: const Text('BACK TO MENU'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (adventureVictory)
              Positioned(
                top: 48,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      9,
                      (index) => TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: Duration(milliseconds: 450 + index * 90),
                        curve: Curves.easeOutBack,
                        builder: (context, value, child) => Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, (1 - value) * -48),
                            child: Transform.rotate(
                              angle: (index.isEven ? 1 : -1) * value * .55,
                              child: child,
                            ),
                          ),
                        ),
                        child: Icon(
                          index.isEven
                              ? Icons.star_rounded
                              : Icons.auto_awesome_rounded,
                          color: palette[index % palette.length],
                          size: 18 + (index % 3) * 7,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _resultStat(String label, String value, Color color) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: .35)),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 26, fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget _victoryMedal(int slot, int count) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: .2, end: 1),
        duration: const Duration(milliseconds: 720),
        curve: Curves.elasticOut,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Column(
          children: [
            _collectibleToken(engine.activeCollectibles[slot], 27),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                  '${_collectibleName(slot)}  $count/${engine.objectives[slot]}',
                  style: const TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      );

  @override
  void dispose() {
    _sessionId++;
    _cancelTimers();
    _dragOverlay?.remove();
    _dragOverlay = null;
    audio.dispose();
    super.dispose();
  }

  Widget _playButton(String title, Color color, VoidCallback onTap) => SizedBox(
        width: double.infinity,
        height: 58,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            elevation: 0,
          ),
          child: Text(title,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2)),
        ),
      );

  Widget _homePage() => Scaffold(
        backgroundColor: navyBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
            child: Column(children: [
              _header(),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BlockMasterLogo(size: 132),
                      const SizedBox(height: 18),
                      const BlockMasterWordmark(fontSize: 30),
                      const SizedBox(height: 8),
                      Text('BEST  $best',
                          style: const TextStyle(
                              color: Color(0xFFFFD15A),
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1)),
                      const SizedBox(height: 8),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _collectibleToken(0, 22),
                            const SizedBox(width: 8),
                            _collectibleToken(1, 22),
                            const SizedBox(width: 8),
                            _collectibleToken(2, 22),
                          ]),
                    ],
                  ),
                ),
              ),
              _playButton('ADVENTURE', palette[1],
                  () => setState(() => choosingLevels = true)),
              const SizedBox(height: 12),
              _playButton('CLASSIC', palette[3], () => _restart()),
              const SizedBox(height: 16),
              Text('$adventureRewards GEMS EARNED',
                  style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .6)),
            ]),
          ),
        ),
      );

  Widget _levelsPage() {
    final scene = _sceneColors(forLevel: unlockedLevel);
    return Scaffold(
      backgroundColor: scene.first,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: scene,
          ),
        ),
        child: SafeArea(
            child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              IconButton(
                  onPressed: () => setState(() => choosingLevels = false),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white)),
              const Expanded(
                  child: Text('ADVENTURE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          letterSpacing: 1.1,
                          color: Colors.white))),
              IconButton(
                  tooltip: 'Audio settings',
                  onPressed: _showAudioSettings,
                  icon:
                      const Icon(Icons.settings_outlined, color: Colors.white)),
            ]),
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: .14)),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('YOUR JOURNEY',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: .6)),
                            SizedBox(height: 4),
                            Text(
                                'Clear stones, unlock the next world.',
                                style: TextStyle(
                                    color: Color(0xFFD5DCF5), fontSize: 11)),
                          ])),
                      _collectibleToken(0, 22),
                      const SizedBox(width: 4),
                      _collectibleToken(1, 22),
                      const SizedBox(width: 4),
                      _collectibleToken(2, 22),
                    ]),
                    const SizedBox(height: 15),
                    Row(children: [
                      Expanded(
                        child: Text(
                            unlockedLevel > adventureLevelCount
                                ? 'ALL LEVELS UNLOCKED'
                                : 'LEVEL $unlockedLevel UNLOCKED',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(0xFFFFD77B),
                                fontSize: 11,
                                fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 8),
                      Text('${completedLevels.length} / 30 CLEARED',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900)),
                    ]),
                    const SizedBox(height: 7),
                    ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (completedLevels.length / 30)
                              .clamp(0.0, 1.0)
                              .toDouble(),
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: .13),
                          valueColor:
                              const AlwaysStoppedAnimation(Color(0xFFFFD15A)),
                        )),
                    const SizedBox(height: 7),
                    Text('$adventureRewards gem rewards collected',
                        style: const TextStyle(
                            color: Color(0xFFD5DCF5),
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              const Expanded(
                child: Text('CHOOSE YOUR LEVEL',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: .8,
                        color: Colors.white)),
              ),
              const SizedBox(width: 8),
              Text('30 CHALLENGES',
                  style: TextStyle(
                      color: muted, fontSize: 10, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 9),
            Expanded(
                child: GridView.builder(
              itemCount: 30,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: .88),
              itemBuilder: (context, index) {
                final number = index + 1;
                final locked = number > unlockedLevel;
                final complete = completedLevels.contains(number);
                final tint =
                    locked ? navyEmpty : palette[index % palette.length];
                final ids = collectibleIdsForLevel(number);
                return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: locked
                          ? null
                          : () => _restart(
                              adventureMode: true, adventureLevel: number),
                      borderRadius: BorderRadius.circular(18),
                      child: CustomPaint(
                        painter: CandyBlockPainter(color: tint),
                        child: SizedBox.expand(
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                        locked
                                            ? Icons.lock_rounded
                                            : (complete
                                                ? Icons.emoji_events_rounded
                                                : Icons.play_arrow_rounded),
                                        color: Colors.white,
                                        size: 22),
                                    const SizedBox(height: 4),
                                    Text('$number',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            fontSize: 22)),
                                    Text(
                                        complete
                                            ? 'CLEARED'
                                            : (locked ? 'LOCKED' : 'PLAY'),
                                        style: const TextStyle(
                                            fontSize: 10,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: .6)),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (final id in ids.take(3)) ...[
                                          Opacity(
                                            opacity: locked ? .35 : 1,
                                            child: _collectibleToken(id, 12),
                                          ),
                                          const SizedBox(width: 3),
                                        ],
                                      ],
                                    ),
                                  ]),
                            ),
                          ),
                        ),
                      ),
                    ));
              },
            )),
          ]),
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!started)
      return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: choosingLevels
              ? KeyedSubtree(
                  key: const ValueKey('adventure-levels'), child: _levelsPage())
              : KeyedSubtree(
                  key: const ValueKey('main-menu'), child: _homePage()));
    final scene = adventure ? _sceneColors() : const [navyBg, navyDeep, navyInk];
    final content = Scaffold(
      backgroundColor: scene.first,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: scene,
          ),
        ),
        child: SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                child: LayoutBuilder(builder: (context, constraints) {
                  final compact = constraints.maxHeight < 680;
                  return Column(children: [
                    _header(),
                    if (adventure) _objectiveHud() else _stats(),
                    if (adventure) ...[const SizedBox(height: 2), _stats()],
                    const SizedBox(height: 6),
                    Expanded(child: _board()),
                    const SizedBox(height: 6),
                    _tray(compact: compact),
                    const SizedBox(height: 4),
                    _actions(),
                  ]);
                }))),
      ),
    );
    return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _exitToMenu();
          }
        },
        child: Stack(key: _gameStackKey, clipBehavior: Clip.none, children: [
          content,
          if (paused || over) _overlay(),
          for (final flight in _gemFlights)
            _GemFlightEffect(
                key: ValueKey(flight.id),
                flight: flight,
                onComplete: () => _removeGemFlight(flight.id))
        ]));
  }
}

class _BlastBurstPainter extends CustomPainter {
  const _BlastBurstPainter({
    required this.progress,
    required this.cells,
    required this.cellSize,
    required this.spacing,
  });
  final double progress;
  final Set<int> cells;
  final double cellSize;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final fade = (1 - progress).clamp(0.0, 1.0);
    final particlePaint = Paint()..style = PaintingStyle.fill;
    final stride = cellSize + spacing;
    final targets = cells.isEmpty ? <int>{0} : cells;
    for (final cell in targets) {
      final row = cell ~/ 8;
      final col = cell % 8;
      final center = Offset(
        col * stride + cellSize / 2,
        row * stride + cellSize / 2,
      );
      final radius = cellSize * (.18 + progress * .55);
      for (var i = 0; i < 8; i++) {
        final angle = (math.pi * 2 * i / 8) + progress * .4;
        final point =
            center + Offset(math.cos(angle), math.sin(angle)) * radius;
        particlePaint.color =
            (i.isEven ? const Color(0xFFFFF1B0) : const Color(0xFFFFB547))
                .withValues(alpha: fade);
        canvas.drawCircle(point, (i.isEven ? 2.8 : 1.8) * fade, particlePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BlastBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.cells != cells;
}

class _GemFlight {
  const _GemFlight(
      {required this.id,
      required this.item,
      required this.from,
      required this.to});
  final String id;
  final int item;
  final Offset from;
  final Offset to;
}

class _GemFlightEffect extends StatefulWidget {
  const _GemFlightEffect(
      {super.key, required this.flight, required this.onComplete});
  final _GemFlight flight;
  final VoidCallback onComplete;

  @override
  State<_GemFlightEffect> createState() => _GemFlightEffectState();
}

class _GemFlightEffectState extends State<_GemFlightEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  )..forward().whenComplete(() {
      if (mounted) widget.onComplete();
    });
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: AnimatedBuilder(
          animation: _curve,
          builder: (context, child) {
            final t = _curve.value;
            final point = Offset.lerp(widget.flight.from, widget.flight.to, t)!;
            final scale = t < .18
                ? .35 + t * 3.2
                : (t < .72 ? 1.0 - (t - .18) * .28 : .85 + (t - .72) * .4);
            return Stack(children: [
              Positioned(
                left: point.dx - 15,
                top: point.dy - 15 - math.sin(t * math.pi) * 24,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: t > .86 ? (1 - t) / .14 : 1,
                    child: Transform.scale(
                      scale: scale,
                      child: SizedBox(
                        width: 30,
                        height: 30,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: collectibleAt(widget.flight.item)
                                    .color
                                    .withValues(alpha: .7),
                                blurRadius: 18,
                                spreadRadius: 2,
                              )
                            ],
                          ),
                          child: CustomPaint(
                              painter:
                                  CollectiblePainter(item: widget.flight.item)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]);
          },
        ),
      );
}
