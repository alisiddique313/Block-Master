// Flutter Material remains the app's UI entry point; silence SDK deprecation metadata and style-only flow lint until upstream migration is stable.
// ignore_for_file: deprecated_member_use, curly_braces_in_flow_control_structures

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BlockMasterApp());

const palette = [
  Color(0xFFE85A62),
  Color(0xFFF0A03A),
  Color(0xFF5CBF4A),
  Color(0xFF3E8FE0),
  Color(0xFFA45AD4),
  Color(0xFFF2C93A),
];

const navyBg = Color(0xFF3D4C9A);
const navyDeep = Color(0xFF33448C);
const navyEmpty = Color(0xFF2B3676);
const navyPanel = Color(0xFF31428A);
const navyInk = Color(0xFF243066);

class BlockMasterApp extends StatefulWidget {
  const BlockMasterApp({super.key});
  @override
  State<BlockMasterApp> createState() => _BlockMasterAppState();
}
class _BlockMasterAppState extends State<BlockMasterApp> {
  bool dark = true;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Block Master', debugShowCheckedModeBanner: false,
    themeMode: ThemeMode.dark,
    theme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: palette[3], brightness: Brightness.dark),
      useMaterial3: true,
      scaffoldBackgroundColor: navyBg,
      canvasColor: navyBg,
    ),
    darkTheme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: palette[3], brightness: Brightness.dark),
      useMaterial3: true,
      scaffoldBackgroundColor: navyBg,
      canvasColor: navyBg,
    ),
    home: GameScreen(onTheme: () => setState(() => dark = !dark)),
  );
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.onTheme});
  final VoidCallback onTheme;
  @override
  State<GameScreen> createState() => _GameScreenState();
}
class _GameScreenState extends State<GameScreen> {
  static const n = 8;
  final random = math.Random();
  // A broader block bag: familiar 1–5 cell pieces, including the common
  // straight, square, T, L, and zig-zag forms used by classic block puzzles.
  final shapes = <List<math.Point<int>>>[
    [const math.Point(0,0)],
    [const math.Point(0,0),const math.Point(1,0)],
    [const math.Point(0,0),const math.Point(0,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0)],
    [const math.Point(0,0),const math.Point(0,1),const math.Point(0,2)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(0,1)],
    [const math.Point(0,0),const math.Point(0,1),const math.Point(1,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(3,0)],
    [const math.Point(0,0),const math.Point(0,1),const math.Point(0,2),const math.Point(0,3)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(0,1),const math.Point(1,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(1,1)],
    [const math.Point(1,0),const math.Point(0,1),const math.Point(1,1),const math.Point(2,1)],
    [const math.Point(0,0),const math.Point(0,1),const math.Point(1,1),const math.Point(2,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(1,1),const math.Point(2,1)],
    [const math.Point(1,0),const math.Point(2,0),const math.Point(0,1),const math.Point(1,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(0,1),const math.Point(1,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(1,1),const math.Point(1,2)],
    [const math.Point(0,0),const math.Point(0,1),const math.Point(0,2),const math.Point(1,2),const math.Point(2,2)],
    [const math.Point(2,0),const math.Point(0,1),const math.Point(1,1),const math.Point(2,1),const math.Point(0,2)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(1,1),const math.Point(1,2),const math.Point(2,2)],
    [const math.Point(1,0),const math.Point(0,1),const math.Point(1,1),const math.Point(1,2),const math.Point(2,2)],
  ];
  List<List<int>> board = List.generate(n, (_) => List.filled(n, -1));
  List<List<math.Point<int>>> pieces = [];
  List<int> colors = [];
  List<List<int>> pieceItems = [];
  List<int> scores = [];
  int score = 0, best = 0, combo = 0, tab = 0, dailyTarget = 1200;
  bool paused = false, over = false, daily = false;
  bool started = false, choosingLevels = false, adventure = false;
  int level = 1, unlockedLevel = 1;
  int? selected;
  double boardCellUnit = 18;
  final FlutterTts tts = FlutterTts();
  bool voiceEnabled = true;
  bool effectsEnabled = true;
  bool musicEnabled = true;
  final AudioPlayer _musicPlayer = AudioPlayer();
  final AudioPlayer _effectsPlayer = AudioPlayer();
  Set<int> previewRows = {};
  Set<int> previewCols = {};
  Set<int> _clearingCells = {};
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
  List<List<int>> collectibles = List.generate(n, (_) => List.filled(n, -1));
  final List<int> collected = [0, 0, 0];
  int? previewRow, previewCol, previewIndex;
  final GlobalKey boardKey = GlobalKey();
  final GlobalKey _gameStackKey = GlobalKey();
  final List<GlobalKey> _objectiveKeys = List.generate(3, (_) => GlobalKey());
  final List<_GemFlight> _gemFlights = [];
  final List<GlobalKey> _boardGeometryKeys = List.generate(3, (_) => GlobalKey());
  final List<GlobalKey> _trayPieceKeys = List.generate(3, (_) => GlobalKey());
  SharedPreferences? prefs;
  bool get isDark => true;
  Color get panel => navyPanel;
  Color get muted => const Color(0xFFD5DCF5);

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    prefs = await SharedPreferences.getInstance();
    best = prefs?.getInt('best') ?? 0;
    scores = prefs?.getStringList('scores')?.map(int.parse).toList() ?? [];
    unlockedLevel = prefs?.getInt('unlockedLevel') ?? 1;
    voiceEnabled = prefs?.getBool('voiceEnabled') ?? true;
    effectsEnabled = prefs?.getBool('effectsEnabled') ?? true;
    musicEnabled = prefs?.getBool('musicEnabled') ?? true;
    completedLevels = (prefs?.getStringList('completedLevels') ?? []).map(int.parse).toSet();
    adventureRewards = prefs?.getInt('adventureRewards') ?? 0;
    try {
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.setVolume(0.18);
      await _effectsPlayer.setVolume(0.82);
      if (musicEnabled) { await _musicPlayer.play(AssetSource('audio/music.wav')); }
    } catch (_) {
      // Audio plugins may be unavailable in widget tests or on unsupported devices.
    }
    try {
      await tts.setLanguage('en-US');
      await tts.setSpeechRate(0.48);
    } catch (_) {
      // Native text-to-speech is unavailable in widget tests or unsupported devices.
    }
    if (mounted) setState(_newPieces);
  }
  void _beep() { if (effectsEnabled) _playEffect('block.wav'); HapticFeedback.selectionClick(); }
  Future<void> _playEffect(String file) async {
    if (!effectsEnabled) return;
    try { await _effectsPlayer.stop(); await _effectsPlayer.play(AssetSource('audio/$file')); } catch (_) { }
  }
  Future<void> _setMusic(bool enabled) async {
    musicEnabled = enabled;
    await prefs?.setBool('musicEnabled', enabled);
    try {
      if (enabled) { await _musicPlayer.resume(); }
      else { await _musicPlayer.pause(); }
    } catch (_) {
      if (enabled) { try { await _musicPlayer.play(AssetSource('audio/music.wav')); } catch (_) { } }
    }
    if (mounted) setState(() {});
  }
  Future<void> _say(String phrase) async {
    if (!voiceEnabled) return;
    try {
      await tts.stop();
      await tts.speak(phrase);
    } catch (_) {
      // Keep gameplay working when the device has no configured TTS engine.
    }
  }
  void _playBlast() {
    _playEffect('blast.wav');
    HapticFeedback.mediumImpact();
  }
  void _setupCollectibles() {
    collectibles = List.generate(n, (_) => List.filled(n, -1));
    collected.setAll(0, [0, 0, 0]);
  }

  // Adventure levels open with a small, readable relic field like a level-based
  // block puzzle: the board is already alive, but every seeded row/column has
  // enough gaps to keep the first moves flexible.
  void _seedAdventureBoard() {
    final seeds = <({int row, int col, int color, int relic})>[
      (row: 0, col: 1, color: 4, relic: 0),
      (row: 0, col: 5, color: 1, relic: 1),
      (row: 1, col: 3, color: 2, relic: 2),
      (row: 2, col: 6, color: 0, relic: -1),
      (row: 3, col: 1, color: 5, relic: -1),
      (row: 4, col: 4, color: 3, relic: 0),
      (row: 5, col: 0, color: 2, relic: 1),
      (row: 6, col: 6, color: 4, relic: 2),
      (row: 7, col: 2, color: 1, relic: -1),
    ];
    for (final seed in seeds) {
      board[seed.row][seed.col] = seed.color;
      collectibles[seed.row][seed.col] = seed.relic;
    }
  }

  void _spawnGemFlights(List<({int item, int cell})> pickups) {
    if (!mounted || !adventure || pickups.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final root = _gameStackKey.currentContext?.findRenderObject() as RenderBox?;
      final boardBox = boardKey.currentContext?.findRenderObject() as RenderBox?;
      if (root == null || boardBox == null) return;
      final rootOrigin = root.localToGlobal(Offset.zero);
      final boardOrigin = boardBox.localToGlobal(Offset.zero);
      final stride = boardCellUnit + _boardSpacing;
      final flights = <_GemFlight>[];
      for (final pickup in pickups) {
        final objectiveBox = _objectiveKeys[pickup.item].currentContext?.findRenderObject() as RenderBox?;
        if (objectiveBox == null) continue;
        final row = pickup.cell ~/ n;
        final col = pickup.cell % n;
        final fromGlobal = boardOrigin + Offset(col * stride + boardCellUnit / 2, row * stride + boardCellUnit / 2);
        final toGlobal = objectiveBox.localToGlobal(objectiveBox.size.center(Offset.zero));
        flights.add(_GemFlight(
          id: '${_placementAnimationId}_${pickup.cell}_${pickup.item}_${_gemFlights.length}',
          item: pickup.item,
          from: fromGlobal - rootOrigin,
          to: toGlobal - rootOrigin,
        ));
      }
      if (flights.isNotEmpty) setState(() => _gemFlights.addAll(flights));
    });
  }

  void _removeGemFlight(String id) {
    if (!mounted) return;
    setState(() => _gemFlights.removeWhere((flight) => flight.id == id));
  }
  bool get _objectivesComplete => collected.every((count) => count >= 5);
  void _showAudioSettings() {
    showModalBottomSheet<void>(
      context: context, backgroundColor: navyDeep,
      builder: (sheetContext) => StatefulBuilder(builder: (context, refresh) => SafeArea(
        child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('AUDIO SETTINGS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          SwitchListTile(title: const Text('Background music'), subtitle: const Text('Relaxing loop during gameplay'), value: musicEnabled, onChanged: (v) { _setMusic(v); refresh(() {}); }),
          SwitchListTile(title: const Text('Sound effects'), subtitle: const Text('Block placement and line-clear effects'), value: effectsEnabled, onChanged: (v) { setState(() { effectsEnabled = v; }); prefs?.setBool('effectsEnabled', v); refresh(() {}); }),
          SwitchListTile(title: const Text('Voice announcements'), subtitle: const Text('Combo callouts during line clears'), value: voiceEnabled, onChanged: (v) { setState(() { voiceEnabled = v; }); prefs?.setBool('voiceEnabled', v); if (!v) { try { tts.stop(); } catch (_) {} } refresh(() {}); }),
        ])),
      )),
    );
  }
  void _newPieces() {
    pieces = List.generate(3, (_) => shapes[random.nextInt(shapes.length)]);
    colors = List.generate(3, (_) => random.nextInt(palette.length));
    pieceItems = List.generate(3, (slot) {
      final items = List.filled(pieces[slot].length, -1);
      if (adventure && items.isNotEmpty) {
        // Put one visible objective into each offered piece. The objective
        // stays attached to that exact block cell when it is placed.
        items[random.nextInt(items.length)] = ((level + slot + collected.fold<int>(0, (a, b) => a + b)) % 3).toInt();
      }
      return items;
    });
  }
  void _exitToMenu() {
    setState(() {
      started = false;
      choosingLevels = adventure && !daily;
      paused = false;
      over = false;
      selected = null;
      tab = 0;
    });
  }

  void _restart({bool challenge = false, bool adventureMode = false, int adventureLevel = 1}) {
    setState(() {
      board = List.generate(n, (_) => List.filled(n, -1)); score = 0; combo = 0;
      paused = false; over = false; daily = challenge; adventure = adventureMode; level = adventureLevel;
      dailyTarget = challenge ? 1200 + (DateTime.now().day % 5) * 200 : (300 + adventureLevel * 150);
      started = true; choosingLevels = false; selected = null; _hasPlacedAnyBlock = false; _newPieces(); tab = 0;
      previewRow = null; previewCol = null; previewIndex = null; previewRows.clear(); previewCols.clear();
      if (adventureMode) { _setupCollectibles(); _seedAdventureBoard(); }
      else { collectibles = List.generate(n, (_) => List.filled(n, -1)); collected.setAll(0, [0, 0, 0]); }
    });
    _beep();
  }
  bool _fits(List<math.Point<int>> shape, int row, int col) {
    for (final p in shape) {
      final r = row + p.y, c = col + p.x;
      if (r < 0 || c < 0 || r >= n || c >= n || board[r][c] != -1) return false;
    }
    return true;
  }
  bool _hasMove() {
    for (final shape in pieces.where((p) => p.isNotEmpty)) {
      for (var r=0;r<n;r++) { for (var c=0;c<n;c++) { if (_fits(shape,r,c)) return true; } }
    }
    return false;
  }
  void _place(int index, int row, int col) {
    if (paused || over || index < 0 || index >= 3 || pieces[index].isEmpty) return;
    final shape = pieces[index];
    if (!_fits(shape,row,col)) return;
    var cleared = 0;
    final pickupFlights = <({int item, int cell})>[];
    final clearIndices = <int>{};
    final placedIndices = <int>{};
    setState(() {
      for (var cell = 0; cell < shape.length; cell++) {
        final p = shape[cell];
        board[row+p.y][col+p.x] = colors[index];
        placedIndices.add((row + p.y) * n + col + p.x);
        collectibles[row+p.y][col+p.x] =
            cell < pieceItems[index].length ? pieceItems[index][cell] : -1;
      }
      score += shape.length * 10;
      final rows = [for (var r=0;r<n;r++) if (board[r].every((v)=>v>=0)) r];
      final cols = [for (var c=0;c<n;c++) if (List.generate(n,(r)=>board[r][c]).every((v)=>v>=0)) c];
      cleared = rows.length + cols.length;
      // Count each collectible once, even when a cell belongs to both a
      // completed row and column.
      for (final r in rows) {
        for (var c = 0; c < n; c++) { clearIndices.add(r * n + c); }
      }
      for (final c in cols) {
        for (var r = 0; r < n; r++) { clearIndices.add(r * n + c); }
      }
      for (final cell in clearIndices) {
        final item = collectibles[cell ~/ n][cell % n];
        if (item >= 0) {
          collected[item]++;
          pickupFlights.add((item: item, cell: cell));
          collectibles[cell ~/ n][cell % n] = -1;
        }
      }
      if (cleared > 0) {
        combo++;
        final bonus = cleared * 100 + (cleared > 1 ? cleared * 50 : 0) + (combo > 1 ? combo * 25 : 0);
        score += bonus;
        _celebrationBonus = bonus;
        _celebrationLabel = combo >= 3 || cleared >= 3 ? 'FANTASTIC!' : (combo >= 2 || cleared >= 2 ? 'AMAZING!' : 'EXCELLENT!');
        _celebrationId++;
        _blastShakeId++;
        for (final r in rows) { for (var c = 0; c < n; c++) { clearIndices.add(r * n + c); board[r][c] = -1; } }
        for (final c in cols) { for (var r=0;r<n;r++) { clearIndices.add(r * n + c); board[r][c] = -1; } }
        _clearingCells = clearIndices;
      } else { combo = 0; _clearingCells.clear(); }
      _justPlacedCells = placedIndices;
      _hasPlacedAnyBlock = true;
      _placementAnimationId++;
      pieces[index] = [];
      pieceItems[index] = [];
      selected = null;
      if (pieces.every((p)=>p.isEmpty)) _newPieces();
      if (score > best) { best = score; prefs?.setInt('best',best); }
      if ((adventure && _objectivesComplete) || (daily && score >= dailyTarget) || !_hasMove()) _finish();
    });
    _spawnGemFlights(pickupFlights);
    Future<void>.delayed(const Duration(milliseconds: 430), () {
      if (mounted) setState(() => _justPlacedCells.clear());
    });
    if (cleared > 0) {
      final activeCelebration = _celebrationId;
      Future<void>.delayed(const Duration(milliseconds: 1100), () {
        if (mounted && _celebrationId == activeCelebration) {
          setState(() => _celebrationLabel = '');
        }
      });
    }
    if (clearIndices.isNotEmpty) {
      Future<void>.delayed(const Duration(milliseconds: 420), () {
        if (mounted) setState(() => _clearingCells.clear());
      });
    }
    _beep();
    // Collectible pickups are intentionally silent: counters and visual feedback
    // communicate progress without collection sounds or spoken callouts.
    final announcements = <String>[];
    if (cleared > 0) {
      _playBlast();
      announcements.add('Boom!');
      if (combo >= 3 || cleared >= 3) announcements.add('Fantastic!');
      else if (combo >= 2 || cleared >= 2) announcements.add('Amazing!');
      else announcements.add('Excellent!');
    }
    // Level completion remains visual-only; no victory sound or voice announcement.
    if (announcements.isNotEmpty) _say(announcements.join(' '));
  }
  void _finish() {
    over = true;
    if (adventure && _objectivesComplete) {
      final firstCompletion = completedLevels.add(level);
      prefs?.setStringList('completedLevels', completedLevels.map((e) => '$e').toList());
      if (level >= unlockedLevel) { unlockedLevel = level + 1; prefs?.setInt('unlockedLevel', unlockedLevel); }
      _lastLevelReward = firstCompletion ? 3 : 0;
      if (firstCompletion) { adventureRewards += 3; prefs?.setInt('adventureRewards', adventureRewards); }
    }
    scores.add(score); scores.sort((a,b)=>b.compareTo(a));
    if (scores.length > 10) scores = scores.take(10).toList();
    prefs?.setStringList('scores',scores.map((e)=>'$e').toList());
  }
  Widget _header() => Row(children: [
    if (started)
      IconButton(
        onPressed: _exitToMenu,
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 22),
      )
    else
      IconButton(
        tooltip: 'How to play',
        onPressed: _showHowToPlay,
        icon: const Icon(Icons.help_outline_rounded, color: Colors.white),
      ),
    if (!started)
      const Expanded(child: Text('BLOCK MASTER', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.25, fontSize: 16, color: Colors.white)))
    else
      const Spacer(),
    IconButton(tooltip:'Audio settings',onPressed:_showAudioSettings,icon:const Icon(Icons.settings_outlined, color: Colors.white, size: 26)),
  ]);

  void _showHowToPlay() {
    showModalBottomSheet<void>(context:context,backgroundColor:navyDeep,isScrollControlled:true,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(28))),builder:(context)=>SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(22,14,22,28),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      Center(child:Container(width:42,height:4,decoration:BoxDecoration(color:Colors.white24,borderRadius:BorderRadius.circular(4)))),
      const SizedBox(height:20),const Text('HOW TO PLAY',style:TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900,letterSpacing:1)),
      const SizedBox(height:16),
      _instructionRow(Icons.touch_app_rounded,'PICK A BLOCK','Touch and hold a shape from the tray.'),
      _instructionRow(Icons.open_with_rounded,'PLACE IT','Drag it onto the board.'),
      _instructionRow(Icons.bolt_rounded,'CLEAR LINES','Complete a full row or column to blast it away.'),
      _instructionRow(Icons.favorite_rounded,'COLLECT RELICS','In Adventure, collect Ruby, Sapphire and Obsidian.'),
      const SizedBox(height:16),SizedBox(width:double.infinity,child:FilledButton(onPressed:()=>Navigator.pop(context),child:const Text('LET’S PLAY'))),
    ]))));
  }

  Widget _instructionRow(IconData icon,String title,String detail)=>Padding(padding:const EdgeInsets.only(bottom:14),child:Row(children:[
    Container(width:42,height:42,decoration:BoxDecoration(color:Colors.white.withValues(alpha:.12),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:Colors.white)),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:11,letterSpacing:.6)),const SizedBox(height:3),Text(detail,style:const TextStyle(color:Color(0xFFADB5CA),fontSize:11))])),
  ]));

  Widget _objectiveHud() => Padding(
    padding: const EdgeInsets.only(top: 2, bottom: 2),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (item) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: _objectiveCard(item),
    ))),
  );

  Widget _objectiveCard(int item) {
    final count = collected[item].clamp(0, 5);
    final color = _collectibleColor(item);
    return SizedBox(
      width: 84,
      child: Column(
        key: _objectiveKeys[item],
        mainAxisSize: MainAxisSize.min,
        children: [
          _collectibleToken(item, 26),
          const SizedBox(height: 2),
          AnimatedSwitcher(duration: const Duration(milliseconds: 260), transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: Text('${5 - count}', key: ValueKey<String>('objective-remaining-$item-${5 - count}'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white))),
          Text(_collectibleName(item).toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 8, letterSpacing: .3, color: color, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  String _collectibleName(int item) => const ['Ruby', 'Sapphire', 'Obsidian'][item];

  Color _collectibleColor(int item) => const [
    Color(0xFFFF6B8A), Color(0xFFFFD15A), Color(0xFFFF7A6A),
  ][item];

  Widget _collectibleToken(int item, double size) {
    final glow = _collectibleColor(item);
    return SizedBox(
      width: size * 1.3,
      height: size * 1.3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: glow.withValues(alpha: .32), blurRadius: size * .42, spreadRadius: 0.5)],
        ),
        child: CustomPaint(painter: _GemTokenPainter(item: item)),
      ),
    );
  }

  Widget _stats() => Column(children: [
    if (!adventure)
      AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: Text('$score', key: ValueKey('score-$score'), style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900, color: Colors.white, height: 1))),
    if (!adventure) const SizedBox(height: 6),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      _stat('SCORE', '$score', Icons.bolt_rounded, Colors.white),
      const SizedBox(width: 18),
      _stat('BEST', '$best', Icons.emoji_events_rounded, const Color(0xFFFFD15A)),
      const SizedBox(width: 18),
      _stat('COMBO', 'x$combo', Icons.local_fire_department_rounded, const Color(0xFFFF8A7A)),
    ]),
  ]);
  Widget _stat(String label,String value,IconData icon,Color color)=>Column(children:[
    Text(label,style:TextStyle(fontSize:9,color:color.withValues(alpha:.86),fontWeight:FontWeight.w900,letterSpacing:.8)),
    const SizedBox(height:2),
    AnimatedSwitcher(duration:const Duration(milliseconds:180),child:Text(value,key:ValueKey('$label-$value'),style:const TextStyle(fontSize:14,fontWeight:FontWeight.w900,color:Colors.white))),
  ]);

  static const double _dragLift = 72;
  static const double _boardSpacing = 4;
  static const double _trayPitch = 20;

  ({Offset origin, double strideX, double strideY})? _readBoardGeometry() {
    final first = _boardGeometryKeys[0].currentContext?.findRenderObject()
        as RenderBox?;
    final nextColumn = _boardGeometryKeys[1].currentContext?.findRenderObject()
        as RenderBox?;
    final nextRow = _boardGeometryKeys[2].currentContext?.findRenderObject()
        as RenderBox?;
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
    final pieceOrigin = pointerGlobal - _dragGrabOffset - const Offset(0, _dragLift);
    final row = ((pieceOrigin.dy - geometry.origin.dy) / geometry.strideY)
        .round();
    final col = ((pieceOrigin.dx - geometry.origin.dx) / geometry.strideX)
        .round();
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
    if (paused || over || index < 0 || index >= pieces.length || pieces[index].isEmpty) {
      return;
    }
    // Measure the pointer against the actual rendered piece, not the
    // surrounding tray/padding. This keeps the exact grabbed cell under the
    // finger when the piece is moved onto the board.
    final trayRender =
        _trayPieceKeys[index].currentContext?.findRenderObject() as RenderBox?;
    final trayLocal = trayRender?.globalToLocal(details.globalPosition) ??
        Offset.zero;
    const trayPitch = _trayPitch;
    final geometry = _readBoardGeometry();
    final scaleX = (geometry?.strideX ?? (boardCellUnit + _boardSpacing)) /
        trayPitch;
    final scaleY = (geometry?.strideY ?? (boardCellUnit + _boardSpacing)) /
        trayPitch;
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
            child: _piece(pieces[index], palette[colors[index]], boardCellUnit + _boardSpacing, items: pieceItems[index]),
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
    final side = box.maxWidth < box.maxHeight ? box.maxWidth : box.maxHeight;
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
                  decoration: const BoxDecoration(color: Colors.transparent),
                ),
              ),
            ),
            GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                        previewRow! + p.y == row && previewCol! + p.x == col);
                final isClearPreview =
                    previewRows.contains(row) || previewCols.contains(col);
                final Color cellColor;
                if (_clearingCells.contains(index)) {
                  cellColor = const Color(0xFFFFC45C);
                } else if (value >= 0) {
                  cellColor = palette[value];
                } else if (isClearPreview) {
                  cellColor = const Color(0xFFFFC45C).withValues(alpha: .42);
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
                        ? Border.all(color: const Color(0xFFFFC45C), width: 1.5)
                        : null,
                    boxShadow: _clearingCells.contains(index)
                        ? const [BoxShadow(color: Color(0xFFFFC45C), blurRadius: 17, spreadRadius: 2)]
                        : (value >= 0
                        ? [
                            BoxShadow(
                              color: palette[value].withValues(alpha: .24),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : (isPreview
                            ? [
                                BoxShadow(
                                  color: palette[colors[previewIndex!]]
                                      .withValues(alpha: .16),
                                  blurRadius: 4,
                                ),
                              ]
                            : const [])),
                  ),
                  child: _clearingCells.contains(index)
                      ? TweenAnimationBuilder<double>(
                          key: ValueKey('blast-cell-$_placementAnimationId-$index'),
                          tween: Tween<double>(begin: .2, end: 1.45),
                          duration: const Duration(milliseconds: 410),
                          curve: Curves.easeOutBack,
                          builder: (context, scale, child) => Opacity(
                            opacity: (1.35 - scale / 1.7).clamp(0.0, 1.0),
                            child: Transform.scale(scale: scale, child: child),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFF0B3), size: 21),
                        )
                      : (value >= 0
                      ? CustomPaint(
                          painter: _CandyBlockPainter(color: palette[value]),
                          child: item >= 0
                              ? Center(
                                  child: _collectibleBadge(
                                    item,
                                    boardCellUnit * .62,
                                    animationKey: ValueKey('board-objective-$index-$item'),
                                  ),
                                )
                              : const SizedBox.expand(),
                        )
                      : (isPreview && previewIndex != null
                          ? CustomPaint(painter: _CandyBlockPainter(color: palette[colors[previewIndex!]].withValues(alpha: .55)), child: const SizedBox.expand())
                          : null)),
                  );
                final animatedCell = _justPlacedCells.contains(index)
                    ? TweenAnimationBuilder<double>(
                        key: ValueKey('placed-cell-$_placementAnimationId-$index'),
                        tween: Tween<double>(begin: .55, end: 1),
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.elasticOut,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: cellWidget,
                      )
                    : cellWidget;
                return KeyedSubtree(key: geometryKey, child: animatedCell);
              },
            ),
            if (_celebrationLabel.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('combo-celebration-$_celebrationId'),
                      tween: Tween<double>(begin: .55, end: 1),
                      duration: const Duration(milliseconds: 760),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) => Opacity(
                        opacity: (scale * 1.15).clamp(0.0, 1.0),
                        child: Transform.scale(scale: scale, child: child),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF4B3BCB), Color(0xFF9B54E8)]),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: .75), width: 1.5),
                          boxShadow: const [BoxShadow(color: Color(0x995F45E8), blurRadius: 28, spreadRadius: 3)],
                        ),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.bolt_rounded, color: Color(0xFFFFE27A), size: 32),
                          Text('COMBO  x$combo', style: const TextStyle(color: Color(0xFFFFE27A), fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2)),
                          Text(_celebrationLabel, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: 1.2, shadows: [Shadow(color: Color(0xAA130B52), blurRadius: 8, offset: Offset(0, 2))])),
                          const SizedBox(height: 3),
                          Text('+$_celebrationBonus', style: const TextStyle(color: Color(0xFFFFE27A), fontSize: 19, fontWeight: FontWeight.w900)),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
                      painter: _BlastBurstPainter(progress: progress),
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

  Widget _tray() => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
    child: Column(
      children: [
        const Text('TOUCH & DRAG', style: TextStyle(color: Color(0xFFD5DCF5), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
        if (!_hasPlacedAnyBlock) ...[
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.touch_app_rounded, color: Color(0xFFFFD15A), size: 18),
            const SizedBox(width: 7),
            Text('Drag a block onto the glowing board', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700)),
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
                        onPointerUp: (event) =>
                            _finishPieceDrag(i, pointerGlobal: event.position),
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
                              key: _trayPieceKeys[i],
                              child: _piece(pieces[i], palette[colors[i]], _trayPitch, items: pieceItems[i]),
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
      tween: Tween<double>(begin: .35, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: _collectibleToken(item, size),
    );
  }

  Widget _piece(List<math.Point<int>> shape, Color color, double pitch, {List<int>? items}) {
    final width = (shape.map((p) => p.x).reduce((a, b) => a > b ? a : b) + 1) * pitch;
    final height = (shape.map((p) => p.y).reduce((a, b) => a > b ? a : b) + 1) * pitch;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: shape.map((p) => Positioned(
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
              painter: _CandyBlockPainter(color: color),
              child: (items != null && shape.indexOf(p) < items.length && items[shape.indexOf(p)] >= 0)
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
        )).toList(),
      ),
    );
  }
  Widget _actions()=>Row(children:[
    Expanded(child:OutlinedButton.icon(
      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white38), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      onPressed:()=>_restart(challenge: daily, adventureMode: adventure, adventureLevel: level),
      icon:const Icon(Icons.refresh),
      label:const Text('RESTART'),
    )),
    const SizedBox(width:10),
    Expanded(child:FilledButton.icon(
      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFB03A), foregroundColor: const Color(0xFF3A2208), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      onPressed:()=>setState(()=>paused=!paused),
      icon:const Icon(Icons.pause),
      label:const Text('PAUSE'),
    )),
  ]);
  Widget _overlay() {
    final adventureVictory = over && adventure && _objectivesComplete;
    final successfulFinish = over &&
        ((daily && score >= dailyTarget) || adventureVictory);
    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
        children: [
          ColoredBox(color: Colors.black.withValues(alpha: .80)),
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
                      ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF8C542C), Color(0xFF633719), Color(0xFF3D2118)])
                      : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [navyPanel, navyDeep]),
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
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var star = 0; star < 3; star++) Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: .1, end: 1),
                            duration: Duration(milliseconds: 500 + star * 180),
                            curve: Curves.elasticOut,
                            builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                            child: const Icon(Icons.star_rounded, color: Color(0xFFFFD45F), size: 43, shadows: [Shadow(color: Color(0xAAFFB52E), blurRadius: 13)]),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _victoryMedal(0, collected[0]),
                          _victoryMedal(1, collected[1]),
                          _victoryMedal(2, collected[2]),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFB547).withValues(alpha: .14),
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
                    ] else ...[
                      Icon(
                        over
                            ? (successfulFinish
                                ? Icons.emoji_events_rounded
                                : Icons.sentiment_satisfied_alt_rounded)
                            : Icons.pause_circle_filled_rounded,
                        size: 58,
                        color: successfulFinish
                            ? const Color(0xFFFFB547)
                            : palette[0],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        over
                            ? (successfulFinish
                                ? 'CHALLENGE COMPLETE'
                                : 'GAME OVER')
                            : 'GAME PAUSED',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 21, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        over
                            ? (adventure
                                ? 'Ruby ${collected[0]}/5 • Diamond ${collected[1]}/5 • Obsidian ${collected[2]}/5'
                                : 'Your score: $score')
                            : 'Your board is waiting.',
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
                              _restart(
                                  adventureMode: true,
                                  adventureLevel: level + 1);
                            } else {
                              _restart(
                                  challenge: daily,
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
                                ? 'NEXT LEVEL'
                                : 'PLAY AGAIN')
                            : 'RESUME'),
                      ),
                    ),
                    if (over)
                      TextButton(
                        onPressed: () => setState(() => tab = 2),
                        child: const Text('VIEW LEADERBOARD'),
                      ),
                  ],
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
                  children: List.generate(9, (index) =>
                    TweenAnimationBuilder<double>(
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

  Widget _victoryMedal(int item, int count) =>
      TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: .2, end: 1),
        duration: const Duration(milliseconds: 720),
        curve: Curves.elasticOut,
        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
        child: Column(
          children: [
            _collectibleToken(item, 27),
            const SizedBox(height: 5),
            Text('${_collectibleName(item)}  $count/5',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
          ],
        ),
      );


  @override
  void dispose() { _dragOverlay?.remove(); _dragOverlay = null; _musicPlayer.dispose().catchError((_) {}); _effectsPlayer.dispose().catchError((_) {}); tts.stop().catchError((_) {}); super.dispose(); }

  Widget _logoBlocks() {
    Widget cell(Color color, {double size = 30, Widget? child}) => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CandyBlockPainter(color: color), child: child ?? const SizedBox.expand()),
    );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        cell(palette[5]), const SizedBox(width: 5), cell(palette[0], child: Center(child: _collectibleToken(0, 16))),
      ]),
      const SizedBox(height: 5),
      Row(mainAxisSize: MainAxisSize.min, children: [
        cell(palette[2]), const SizedBox(width: 5), cell(palette[3]), const SizedBox(width: 5), cell(palette[1], child: Center(child: _collectibleToken(1, 16))),
      ]),
      const SizedBox(height: 5),
      Row(mainAxisSize: MainAxisSize.min, children: [
        cell(palette[4]), const SizedBox(width: 5), cell(palette[5]), const SizedBox(width: 5), cell(palette[0]), const SizedBox(width: 5), cell(palette[2], child: Center(child: _collectibleToken(2, 16))),
      ]),
    ]);
  }

  Widget _playButton(String title, Color color, VoidCallback onTap) => SizedBox(
    width: double.infinity,
    height: 58,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 0,
      ),
      child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
    ),
  );

  Widget _homePage() => Scaffold(
    backgroundColor: navyBg,
    body: SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
      child: Column(children: [
        _header(),
        const Spacer(),
        _logoBlocks(),
        const SizedBox(height: 18),
        const Text('BLOCK MASTER', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
        const SizedBox(height: 8),
        Text('BEST  $best', style: const TextStyle(color: Color(0xFFFFD15A), fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _collectibleToken(0, 22), const SizedBox(width: 8), _collectibleToken(1, 22), const SizedBox(width: 8), _collectibleToken(2, 22),
        ]),
        const Spacer(),
        _playButton('ADVENTURE', palette[1], () => setState(() => choosingLevels = true)),
        const SizedBox(height: 12),
        _playButton('CLASSIC', palette[3], () => _restart()),
        const SizedBox(height: 16),
        Text('$adventureRewards RELICS EARNED', style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .6)),
      ]),
    )),
  );

  Widget _levelsPage() => Scaffold(
    backgroundColor: navyBg,
    body: SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconButton(onPressed: () => setState(() => choosingLevels = false), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white)),
          const Expanded(child: Text('ADVENTURE', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: .8, color: Colors.white))),
          IconButton(tooltip: 'Audio settings', onPressed: _showAudioSettings, icon: const Icon(Icons.settings_outlined, color: Colors.white)),
        ]),
        const SizedBox(height: 7),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: navyDeep,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('YOUR JOURNEY', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: .6)),
                SizedBox(height: 4),
                Text('Collect hearts, stars and berries to clear each level.', style: TextStyle(color: Color(0xFFD5DCF5), fontSize: 9)),
              ])),
              _collectibleToken(0, 25), const SizedBox(width: 7), _collectibleToken(1, 25),
            ]),
            const SizedBox(height: 15),
            Row(children: [
              Text('LEVEL $unlockedLevel UNLOCKED', style: const TextStyle(color: Color(0xFFFFD77B), fontSize: 9, fontWeight: FontWeight.w900)),
              const Spacer(),
              Text('${completedLevels.length} / 30 CLEARED', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 7),
            ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
              value: (completedLevels.length / 30).clamp(0.0, 1.0).toDouble(), minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: .13),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD15A)),
            )),
            const SizedBox(height: 7),
            Text('$adventureRewards relic rewards collected', style: const TextStyle(color: Color(0xFFD5DCF5), fontSize: 9, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          const Text('CHOOSE YOUR LEVEL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: .8, color: Colors.white)),
          const Spacer(), Text('30 CHALLENGES', style: TextStyle(color: muted, fontSize: 8, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 9),
        Expanded(child: GridView.builder(
          itemCount: 30,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: .92),
          itemBuilder: (context, index) {
            final number = index + 1;
            final locked = number > unlockedLevel;
            final complete = completedLevels.contains(number);
            final tint = locked ? navyEmpty : palette[index % palette.length];
            return Material(color: Colors.transparent, child: InkWell(
              onTap: locked ? null : () => _restart(adventureMode: true, adventureLevel: number),
              borderRadius: BorderRadius.circular(16),
              child: CustomPaint(
                painter: _CandyBlockPainter(color: tint),
                child: SizedBox.expand(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(locked ? Icons.lock_rounded : (complete ? Icons.stars_rounded : Icons.favorite_rounded), color: Colors.white, size: 20),
                    const SizedBox(height: 4),
                    Text('$number', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 16)),
                    Text(complete ? 'CLEARED' : (locked ? 'LOCKED' : 'PLAY'), style: const TextStyle(fontSize: 7, color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: .5)),
                  ]),
                ),
              ),
            ));
          },
        )),
      ]),
    )),
  );

  @override
  Widget build(BuildContext context) {
    if (!started) return AnimatedSwitcher(duration:const Duration(milliseconds:300),switchInCurve:Curves.easeOutCubic,switchOutCurve:Curves.easeInCubic,child:choosingLevels?KeyedSubtree(key:const ValueKey('adventure-levels'),child:_levelsPage()):KeyedSubtree(key:const ValueKey('main-menu'),child:_homePage()));
    final content=Scaffold(
      backgroundColor: navyBg,
      body:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(14,4,14,10),child:Column(children:[
        _header(),
        if(adventure) _objectiveHud() else _stats(),
        if(adventure) ...[const SizedBox(height:2), _stats()],
        const SizedBox(height:6),
        Expanded(child:_board()),const SizedBox(height:6),_tray(),const SizedBox(height:4),_actions(),
      ]))),
    );
    return PopScope<Object?>(canPop:false,onPopInvokedWithResult:(didPop,result){if(!didPop){_exitToMenu();}},child:Stack(key:_gameStackKey,clipBehavior:Clip.none,children:[content,if(paused||over)_overlay(),for(final flight in _gemFlights)_GemFlightEffect(key:ValueKey(flight.id),flight:flight,onComplete:()=>_removeGemFlight(flight.id))]));
  }

}



class _BlastBurstPainter extends CustomPainter {
  const _BlastBurstPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * (.12 + progress * .62);
    final fade = (1 - progress).clamp(0.0, 1.0);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * fade
      ..color = const Color(0xFFFFD36B).withValues(alpha: .72 * fade);
    canvas.drawCircle(center, radius, ringPaint);
    final particlePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 24; i++) {
      final angle = (math.pi * 2 * i / 24) + (progress * .35);
      final distance = radius * (i.isEven ? 1 : .78);
      final point = center + Offset(math.cos(angle), math.sin(angle)) * distance;
      particlePaint.color = (i % 3 == 0
              ? const Color(0xFFFFF1B0)
              : (i % 3 == 1 ? const Color(0xFFFFB547) : const Color(0xFF73E5FF)))
          .withValues(alpha: fade);
      canvas.drawCircle(point, (i.isEven ? 3.2 : 2.1) * fade, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BlastBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _GemFlight {
  const _GemFlight({required this.id, required this.item, required this.from, required this.to});
  final String id;
  final int item;
  final Offset from;
  final Offset to;
}

class _GemFlightEffect extends StatefulWidget {
  const _GemFlightEffect({super.key, required this.flight, required this.onComplete});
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
        final scale = t < .72 ? 1.0 - t * .25 : .82 + (t - .72) * .5;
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
                        boxShadow: [BoxShadow(
                          color: const [Color(0xFFFF6B8A), Color(0xFFFFD15A), Color(0xFFFF7A6A)][widget.flight.item].withValues(alpha: .7),
                          blurRadius: 18,
                          spreadRadius: 2,
                        )],
                      ),
                      child: CustomPaint(painter: _GemTokenPainter(item: widget.flight.item)),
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

class _GemTokenPainter extends CustomPainter {
  const _GemTokenPainter({required this.item});
  final int item;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (item == 0) {
      final path = Path()
        ..moveTo(w * .50, h * .88)
        ..cubicTo(w * .08, h * .62, w * .02, h * .34, w * .24, h * .20)
        ..cubicTo(w * .38, h * .10, w * .50, h * .24, w * .50, h * .34)
        ..cubicTo(w * .50, h * .24, w * .62, h * .10, w * .76, h * .20)
        ..cubicTo(w * .98, h * .34, w * .92, h * .62, w * .50, h * .88)
        ..close();
      canvas.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFF8AA8), Color(0xFFFF3D6E), Color(0xFFD01848)]).createShader(Offset.zero & size));
      canvas.drawCircle(Offset(w * .34, h * .30), w * .08, Paint()..color = Colors.white.withValues(alpha: .85));
    } else if (item == 1) {
      final path = Path();
      for (var i = 0; i < 5; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / 5;
        final point = Offset(w * .5 + math.cos(angle) * w * .42, h * .52 + math.sin(angle) * h * .42);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF1A8), Color(0xFFFFC43A), Color(0xFFE08A12)]).createShader(Offset.zero & size));
      canvas.drawCircle(Offset(w * .40, h * .38), w * .07, Paint()..color = Colors.white.withValues(alpha: .8));
    } else {
      final berry = RRect.fromRectAndRadius(Rect.fromLTWH(w * .22, h * .28, w * .56, h * .62), Radius.circular(w * .28));
      canvas.drawRRect(berry, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFF7A72), Color(0xFFE23A3A), Color(0xFFB01E28)]).createShader(Offset.zero & size));
      final leaf = Paint()..color = const Color(0xFF4CB84A);
      canvas.drawOval(Rect.fromCenter(center: Offset(w * .38, h * .24), width: w * .22, height: h * .16), leaf);
      canvas.drawOval(Rect.fromCenter(center: Offset(w * .62, h * .24), width: w * .22, height: h * .16), leaf);
      canvas.drawOval(Rect.fromCenter(center: Offset(w * .50, h * .18), width: w * .18, height: h * .14), leaf);
      final seed = Paint()..color = const Color(0xFFFFE08A);
      for (final seedPoint in [Offset(w * .38, h * .48), Offset(w * .58, h * .52), Offset(w * .46, h * .64), Offset(w * .62, h * .70)]) {
        canvas.drawCircle(seedPoint, w * .035, seed);
      }
      canvas.drawCircle(Offset(w * .36, h * .40), w * .06, Paint()..color = Colors.white.withValues(alpha: .7));
    }
  }

  @override
  bool shouldRepaint(covariant _GemTokenPainter oldDelegate) => oldDelegate.item != item;
}

class _CandyBlockPainter extends CustomPainter {
  const _CandyBlockPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final radius = Radius.circular(size.shortestSide * .22);
    final outer = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(outer, Paint()..color = Color.lerp(color, Colors.black, .22)!);
    final face = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .04, size.height * .03, size.width * .92, size.height * .86),
      Radius.circular(size.shortestSide * .18),
    );
    canvas.drawRRect(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, .34)!,
            color,
            Color.lerp(color, Colors.black, .10)!,
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * .16, size.height * .10, size.width * .68, size.height * .22),
        Radius.circular(size.shortestSide * .12),
      ),
      Paint()..color = Colors.white.withValues(alpha: .28),
    );
  }

  @override
  bool shouldRepaint(covariant _CandyBlockPainter oldDelegate) => oldDelegate.color != color;
}

class GridPainter extends CustomPainter{
  GridPainter({required this.board,required this.dark});
  final List<List<int>> board;final bool dark;
  @override
  void paint(Canvas canvas,Size size){
    final cell=size.width/8;final empty=Paint()..color=navyEmpty;
    final border=Paint()..color=navyDeep..style=PaintingStyle.stroke..strokeWidth=.6;
    for(var r=0;r<8;r++){for(var c=0;c<8;c++){
      final rect=Rect.fromLTWH(c*cell+2,r*cell+2,cell-4,cell-4);final rr=RRect.fromRectAndRadius(rect,Radius.circular(cell*.13));
      canvas.drawRRect(rr,empty);canvas.drawRRect(rr,border);
      final value = board[r][c];
      if (value >= 0) {
        canvas.drawRRect(rr, Paint()..color = palette[value]);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.deflate(1.5),
            Radius.circular(cell * .13),
          ),
          Paint()
            ..color = Colors.white.withValues(alpha: .17)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }}
  }
  @override
  bool shouldRepaint(covariant GridPainter old)=>old.board!=board||old.dark!=dark;
}
