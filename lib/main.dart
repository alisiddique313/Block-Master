// Flutter Material remains the app's UI entry point; silence SDK deprecation metadata and style-only flow lint until upstream migration is stable.
// ignore_for_file: deprecated_member_use, curly_braces_in_flow_control_structures

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BlockMasterApp());

const palette = [Color(0xFF756BFF), Color(0xFFFFB547), Color(0xFF32C6A6), Color(0xFFFF6B83), Color(0xFF55A6F6), Color(0xFFB47BEB)];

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
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: palette[0]), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF2F3F9)),
    darkTheme: ThemeData(brightness: Brightness.dark, colorScheme: ColorScheme.fromSeed(seedColor: palette[0], brightness: Brightness.dark), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFF090E1B)),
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
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get panel => isDark ? const Color(0xFF1B1F2D) : Colors.white;
  Color get muted => isDark ? const Color(0xFF9299AE) : const Color(0xFF777D91);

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
      context: context, backgroundColor: panel,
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
        for (final r in rows) { for (var c=0;c<n;c++) { clearIndices.add(r * n + c); board[r][c] = -1; } }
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
    if (started) IconButton(onPressed: _exitToMenu, icon: const Icon(Icons.arrow_back_rounded)),
    Container(width:43,height:43,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF9B8CFF),Color(0xFF5144D8),Color(0xFF29245F)]),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFFC8C0FF).withValues(alpha:.6)),boxShadow:const [BoxShadow(color:Color(0x554F43D9),blurRadius:14,offset:Offset(0,5))]),child:const Icon(Icons.grid_view_rounded,color:Colors.white,size:25)),
    const SizedBox(width:10),
    const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('BLOCK MASTER',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.25,fontSize:14)),Text('PUZZLE • RELAX • REPEAT',style:TextStyle(fontSize:8,letterSpacing:1.05,color:Color(0xFF9B8CFF),fontWeight:FontWeight.w800))])),
    if (!started) IconButton(tooltip:'How to play',onPressed:_showHowToPlay,icon:const Icon(Icons.help_outline_rounded)),
    IconButton(tooltip:'Audio settings',onPressed:_showAudioSettings,icon:const Icon(Icons.settings_rounded)),
    IconButton(tooltip:'Change theme',onPressed:widget.onTheme,icon:Icon(isDark?Icons.light_mode_rounded:Icons.dark_mode_rounded)),
  ]);

  void _showHowToPlay() {
    showModalBottomSheet<void>(context:context,backgroundColor:const Color(0xFF151B2D),isScrollControlled:true,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(28))),builder:(context)=>SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(22,14,22,28),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      Center(child:Container(width:42,height:4,decoration:BoxDecoration(color:Colors.white24,borderRadius:BorderRadius.circular(4)))),
      const SizedBox(height:20),const Text('HOW TO PLAY',style:TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900,letterSpacing:1)),
      const SizedBox(height:16),
      _instructionRow(Icons.touch_app_rounded,'PICK A BLOCK','Touch and hold a shape from the tray.'),
      _instructionRow(Icons.open_with_rounded,'PLACE IT','Drag it onto the glowing 8 × 8 board.'),
      _instructionRow(Icons.bolt_rounded,'CLEAR LINES','Complete a full row or column to blast it away.'),
      _instructionRow(Icons.diamond_rounded,'COLLECT RELICS','In Adventure, collect Ruby, Diamond and Obsidian.'),
      const SizedBox(height:16),SizedBox(width:double.infinity,child:FilledButton(onPressed:()=>Navigator.pop(context),child:const Text('LET’S PLAY'))),
    ]))));
  }

  Widget _instructionRow(IconData icon,String title,String detail)=>Padding(padding:const EdgeInsets.only(bottom:14),child:Row(children:[
    Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xFF8178FF).withValues(alpha:.16),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:const Color(0xFFB6AAFF))),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:11,letterSpacing:.6)),const SizedBox(height:3),Text(detail,style:const TextStyle(color:Color(0xFFADB5CA),fontSize:11))])),
  ]));

  Widget _objectiveHud() => Container(
    margin: const EdgeInsets.only(top: 5),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C2B50), Color(0xFF101A32)]),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFF5276D8).withValues(alpha: .42)),
      boxShadow: const [BoxShadow(color: Color(0x332D5BC6), blurRadius: 12, offset: Offset(0, 4))],
    ),
    child: Row(children: List.generate(3, (item) => Expanded(child: _objectiveCard(item)))),
  );

  Widget _objectiveCard(int item) {
    final count = collected[item].clamp(0, 5);
    final color = _collectibleColor(item);
    return Container(
      key: _objectiveKeys[item],
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(children: [
        _collectibleToken(item, 27),
        const SizedBox(width: 4),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(_collectibleName(item).toUpperCase(), maxLines: 1, style: TextStyle(fontSize: 8, letterSpacing: .45, color: color, fontWeight: FontWeight.w900))),
          const SizedBox(height: 2),
          AnimatedSwitcher(duration: const Duration(milliseconds: 180), transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: Text('$count/5', key: ValueKey<int>(count), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900))),
          const SizedBox(height: 3),
          ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: count / 5, minHeight: 3, backgroundColor: color.withValues(alpha: .15), valueColor: AlwaysStoppedAnimation<Color>(color))),
        ])),
      ]),
    );
  }

  String _collectibleName(int item) => const ['Ruby', 'Sapphire', 'Obsidian'][item];

  Color _collectibleColor(int item) => const [
    Color(0xFFFF527A), Color(0xFF42D8FF), Color(0xFFB5A7FF),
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

  Widget _stats() => Container(
    padding:const EdgeInsets.symmetric(horizontal:7,vertical:5),
    decoration:BoxDecoration(color:const Color(0xFF121A2D),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFF5268A8).withValues(alpha:.35))),
    child:Row(children:[_stat('SCORE','$score',Icons.bolt_rounded,const Color(0xFF8F83FF)),const SizedBox(width:7),_stat('BEST','$best',Icons.emoji_events_rounded,const Color(0xFFFFC45C)),const SizedBox(width:7),_stat('COMBO','x$combo',Icons.local_fire_department_rounded,const Color(0xFFFF718F))]),
  );
  Widget _stat(String label,String value,IconData icon,Color color)=>Expanded(child:Container(
    padding:const EdgeInsets.symmetric(vertical:5),
    decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[color.withValues(alpha:.13),color.withValues(alpha:.035)]),borderRadius:BorderRadius.circular(12),border:Border.all(color:color.withValues(alpha:.22))),
    child:Column(children:[Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,size:12,color:color),const SizedBox(width:4),Text(label,style:TextStyle(fontSize:8,color:color,fontWeight:FontWeight.w900,letterSpacing:.65))]),const SizedBox(height:4),AnimatedSwitcher(duration:const Duration(milliseconds:180),child:Text(value,key:ValueKey(value),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900)))]),
  ));

  static const double _dragLift = 72;
  static const double _boardSpacing = 3;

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
    const trayPitch = 14.0;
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
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF263D70), Color(0xFF101A35), Color(0xFF080E20)]),
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: const Color(0xFF6279C7), width: 2.5),
                    boxShadow: const [
                      BoxShadow(color: Color(0x883D65D8), blurRadius: 22, offset: Offset(0, 8)),
                    ],
                  ),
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
                  cellColor = isDark
                      ? const Color(0xFF1B1F2D)
                      : const Color(0xFFE5E8F2);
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
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: isClearPreview
                          ? const Color(0xFFFFC45C)
                          : (isDark
                              ? const Color(0xFF303548)
                              : const Color(0xFFD0D5E3)),
                      width: isClearPreview ? 1.5 : .6,
                    ),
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
                  foregroundDecoration: value >= 0 && !_clearingCells.contains(index)
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(7),
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                            colors: [Colors.white.withValues(alpha: .28), Colors.transparent, Colors.black.withValues(alpha: .16)],
                            stops: const [0, .42, 1]),
                        )
                      : null,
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
                      : (item >= 0 && value >= 0
                      ? Center(
                          child: _collectibleBadge(
                            item,
                            17,
                            animationKey: ValueKey('board-objective-$index-$item'),
                          ),
                        )
                      : null),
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
          ],
          ),
        ),
      ),
    );
  });

  Widget _tray() => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF202B49), Color(0xFF121A2D)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF6078B9).withValues(alpha: .28))),
    child: Column(
      children: [
        Row(
          children: [
            Text('YOUR BLOCKS', style: const TextStyle(color: Color(0xFFE2E5FF), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
            const Spacer(),
            Text('TOUCH & DRAG', style: const TextStyle(color: Color(0xFF9EACD0), fontSize: 9, fontWeight: FontWeight.w800)),
          ],
        ),
        if (!_hasPlacedAnyBlock) ...[
          const SizedBox(height: 7),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.touch_app_rounded, color: Color(0xFFFFC45C), size: 20),
            const SizedBox(width: 7),
            Text('Drag a block onto the glowing board', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_double_arrow_up_rounded, color: Color(0xFFFFC45C), size: 16),
          ]),
        ],
        const SizedBox(height: 10),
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
                              child: _piece(pieces[i], palette[colors[i]], 14, items: pieceItems[i]),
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
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(color, Colors.white, .24)!, color, Color.lerp(color, Colors.black, .20)!],
              ),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white.withValues(alpha: .30), width: 1),
              boxShadow: [BoxShadow(color: color.withValues(alpha: .24), blurRadius: 4, offset: const Offset(0, 2))],
            ),
            child: (items != null && shape.indexOf(p) < items.length && items[shape.indexOf(p)] >= 0)
                ? Center(
                    child: _collectibleBadge(
                      items[shape.indexOf(p)],
                      pitch * .68,
                      animationKey: ValueKey(
                        'piece-objective-${shape.indexOf(p)}-${items[shape.indexOf(p)]}',
                      ),
                    ),
                  )
                : null,
          ),
        )).toList(),
      ),
    );
  }
  Widget _actions()=>Row(children:[
    Expanded(child:OutlinedButton.icon(onPressed:()=>_restart(),icon:const Icon(Icons.refresh),label:const Text('RESTART'))),
    const SizedBox(width:10),Expanded(child:FilledButton.icon(onPressed:()=>setState(()=>paused=!paused),icon:const Icon(Icons.pause),label:const Text('PAUSE'))),
  ]);
  Widget _page() {
    if (tab == 1) {
      final progress=(score/dailyTarget).clamp(0.0,1.0).toDouble();
      return SingleChildScrollView(child:Padding(padding:const EdgeInsets.fromLTRB(2,16,2,24),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        _sectionHeading('DAILY QUEST','A fresh challenge every day'),const SizedBox(height:14),
        Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF3C286E),Color(0xFF1B2345),Color(0xFF111A2D)]),borderRadius:BorderRadius.circular(25),border:Border.all(color:const Color(0xFFB18AFF).withValues(alpha:.45)),boxShadow:const [BoxShadow(color:Color(0x443E2D9B),blurRadius:22,offset:Offset(0,9))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[const Expanded(child:Text('THE DAILY\nBLOCK RUSH',style:TextStyle(color:Colors.white,fontSize:25,height:1.05,fontWeight:FontWeight.w900))),Container(width:74,height:74,decoration:const BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:[Color(0xFFFFD878),Color(0xFFE98A45)])),child:const Icon(Icons.bolt_rounded,color:Color(0xFF633B24),size:42))]),
          const SizedBox(height:14),Text('Clear lines and reach $dailyTarget points to complete today’s mission.',style:const TextStyle(color:Color(0xFFD0D3E8),fontSize:12,height:1.45)),
          const SizedBox(height:18),Row(children:[const Text('MISSION PROGRESS',style:TextStyle(color:Color(0xFFBEB4FF),fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.8)),const Spacer(),Text('$score / $dailyTarget',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:12))]),
          const SizedBox(height:8),ClipRRect(borderRadius:BorderRadius.circular(10),child:LinearProgressIndicator(value:progress,minHeight:9,backgroundColor:Colors.white.withValues(alpha:.13),valueColor:const AlwaysStoppedAnimation(Color(0xFFFFC45C)))),
          const SizedBox(height:17),Row(children:[const Icon(Icons.calendar_month_rounded,color:Color(0xFFFFD47B),size:17),const SizedBox(width:7),Text('${DateTime.now().day.toString().padLeft(2,'0')} / ${DateTime.now().month.toString().padLeft(2,'0')} / ${DateTime.now().year}',style:const TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w700)),const Spacer(),const Text('REWARD  •  500 XP',style:TextStyle(color:Color(0xFFFFD47B),fontSize:9,fontWeight:FontWeight.w900))]),
          const SizedBox(height:16),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>_restart(challenge:true),icon:const Icon(Icons.play_arrow_rounded),label:const Text('PLAY DAILY CHALLENGE'),style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFC45C),foregroundColor:const Color(0xFF39244B),padding:const EdgeInsets.symmetric(vertical:14)))),
        ])),
        const SizedBox(height:18),_sectionHeading('DAILY RULES','Keep the board clear'),const SizedBox(height:10),
        _infoTile(Icons.grid_4x4_rounded,'8 × 8 board','Plan every placement carefully.',const Color(0xFF8E83FF)),
        _infoTile(Icons.all_inclusive_rounded,'No time limit','Take your time and find the best move.',const Color(0xFF42D7B2)),
      ])));
    }
    if (tab == 2) {
      return SingleChildScrollView(child:Padding(padding:const EdgeInsets.fromLTRB(2,16,2,24),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        _sectionHeading('HALL OF FAME','Your best puzzle runs'),const SizedBox(height:14),
        Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF47351F),Color(0xFF242039),Color(0xFF151B2C)]),borderRadius:BorderRadius.circular(23),border:Border.all(color:const Color(0xFFFFC45C).withValues(alpha:.38))),child:Row(children:[const Icon(Icons.emoji_events_rounded,color:Color(0xFFFFD36C),size:48),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('PERSONAL BEST',style:TextStyle(color:Color(0xFFFFD36C),fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1)),Text('$best',style:const TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.w900)),const Text('Keep playing to climb your own leaderboard.',style:TextStyle(color:Color(0xFFBEC4D6),fontSize:10))]))])),
        const SizedBox(height:18),_sectionHeading('TOP RUNS','Saved on this device'),const SizedBox(height:8),
        if(scores.isEmpty)_infoTile(Icons.sports_esports_rounded,'Your story starts here','Play a round and your top scores will appear here.',const Color(0xFF8E83FF)),
        for(var i=0;i<scores.length;i++)Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.symmetric(horizontal:14,vertical:12),decoration:BoxDecoration(color:const Color(0xFF171F32),borderRadius:BorderRadius.circular(15),border:Border.all(color:i==0?const Color(0xFFFFC45C).withValues(alpha:.4):Colors.white.withValues(alpha:.06))),child:Row(children:[Container(width:34,height:34,decoration:BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:i==0?const [Color(0xFFFFDA7A),Color(0xFFCB8138)]:[const Color(0xFF59627F),const Color(0xFF303A56)])),child:Center(child:Text('${i+1}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900)))),const SizedBox(width:12),Expanded(child:Text(i==0?'Champion run':'Puzzle run',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),Text('${scores[i]} pts',style:const TextStyle(color:Color(0xFFFFD36C),fontWeight:FontWeight.w900))])),
      ])));
    }
    return _profilePage();
  }

  Widget _sectionHeading(String title,String subtitle)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900,letterSpacing:.9)),const SizedBox(height:3),Text(subtitle,style:TextStyle(color:muted,fontSize:10))]);
  Widget _infoTile(IconData icon,String title,String detail,Color color)=>Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF171F32),borderRadius:BorderRadius.circular(16),border:Border.all(color:color.withValues(alpha:.24))),child:Row(children:[Container(width:38,height:38,decoration:BoxDecoration(color:color.withValues(alpha:.15),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:color)),const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:11)),const SizedBox(height:3),Text(detail,style:TextStyle(color:muted,fontSize:10))]))]));
  Widget _profilePage()=>SingleChildScrollView(child:Padding(padding:const EdgeInsets.fromLTRB(2,16,2,24),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _sectionHeading('PLAYER PROFILE','Your Block Master journey'),const SizedBox(height:14),
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF29245F),Color(0xFF17213B)]),borderRadius:BorderRadius.circular(24),border:Border.all(color:const Color(0xFF9A8CFF).withValues(alpha:.4))),child:Row(children:[Container(width:62,height:62,decoration:const BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:[Color(0xFFFFD878),Color(0xFFE77D55)])),child:const Icon(Icons.person_rounded,color:Color(0xFF4C2C34),size:36)),const SizedBox(width:14),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('BLOCK EXPLORER',style:TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900)),SizedBox(height:4),Text('Offline player • Level up your skills',style:TextStyle(color:Color(0xFFC8C9E0),fontSize:10))])),const Icon(Icons.verified_rounded,color:Color(0xFF70E0BD),size:25)])),
    const SizedBox(height:14),Row(children:[_profileStat('BEST SCORE','$best',const Color(0xFFFFC45C)),const SizedBox(width:8),_profileStat('LEVELS','$unlockedLevel',const Color(0xFF9B8CFF)),const SizedBox(width:8),_profileStat('RELICS','$adventureRewards',const Color(0xFF42D7B2))]),
    const SizedBox(height:18),_sectionHeading('COLLECTION','Rare relics from your adventure'),const SizedBox(height:10),
    Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:const Color(0xFF171F32),borderRadius:BorderRadius.circular(18)),child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:List.generate(3,(i)=>Column(children:[_collectibleToken(i,32),const SizedBox(height:7),Text(_collectibleName(i).toUpperCase(),style:TextStyle(color:_collectibleColor(i),fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.5))])))),
    const SizedBox(height:18),_sectionHeading('PREFERENCES','Make the game yours'),const SizedBox(height:8),_infoTile(Icons.music_note_rounded,'Audio settings','Music, effects and voice announcements',const Color(0xFF8E83FF)),
    FilledButton.icon(onPressed:_showAudioSettings,icon:const Icon(Icons.tune_rounded),label:const Text('OPEN SETTINGS')),
    const SizedBox(height:8),OutlinedButton.icon(onPressed:widget.onTheme,icon:Icon(isDark?Icons.light_mode_rounded:Icons.dark_mode_rounded),label:Text(isDark?'SWITCH TO LIGHT THEME':'SWITCH TO DARK THEME')),
    const SizedBox(height:8),TextButton.icon(onPressed:_showHowToPlay,icon:const Icon(Icons.help_outline_rounded),label:const Text('HOW TO PLAY')),
  ])));
  Widget _profileStat(String label,String value,Color color)=>Expanded(child:Container(padding:const EdgeInsets.symmetric(vertical:13,horizontal:5),decoration:BoxDecoration(color:const Color(0xFF171F32),borderRadius:BorderRadius.circular(14),border:Border.all(color:color.withValues(alpha:.24))),child:Column(children:[Text(label,style:TextStyle(color:color,fontSize:8,fontWeight:FontWeight.w900)),const SizedBox(height:5),Text(value,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900))])));

  Widget _overlay() {
    final adventureVictory = over && adventure && _objectivesComplete;
    final successfulFinish = over &&
        ((daily && score >= dailyTarget) || adventureVictory);
    return Positioned.fill(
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
                decoration: BoxDecoration(
                  gradient: adventureVictory
                      ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF8C542C), Color(0xFF633719), Color(0xFF3D2118)])
                      : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [panel, const Color(0xFF171B2C)]),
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
                            fontWeight: FontWeight.w900, fontSize: 21),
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

  Widget _homePage() => Scaffold(
    body:SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(18,12,18,26),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _header(),const SizedBox(height:18),
      Container(padding:const EdgeInsets.fromLTRB(20,20,20,18),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF40368F),Color(0xFF202A55),Color(0xFF11192D)]),borderRadius:BorderRadius.circular(28),border:Border.all(color:const Color(0xFFA99AFF).withValues(alpha:.48)),boxShadow:const [BoxShadow(color:Color(0x553E32B8),blurRadius:26,offset:Offset(0,12))]),child:Stack(children:[
        Positioned(right:-10,top:5,child:Opacity(opacity:.13,child:Icon(Icons.grid_4x4_rounded,size:142,color:Colors.white))),
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Container(width:38,height:38,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFFFD878),Color(0xFFE77D55)]),borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.workspace_premium_rounded,color:Color(0xFF4A2C36),size:23)),const SizedBox(width:10),const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('THE ULTIMATE BLOCK PUZZLE',style:TextStyle(color:Color(0xFFFFD98A),fontSize:8,fontWeight:FontWeight.w900,letterSpacing:1)),Text('BLOCK MASTER',style:TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900,letterSpacing:1))]),const Spacer(),IconButton(onPressed:_showHowToPlay,icon:const Icon(Icons.help_outline_rounded,color:Colors.white70))]),
          const SizedBox(height:20),const Text('THINK. PLACE.\nBLAST YOUR WAY.',style:TextStyle(color:Colors.white,fontSize:27,height:1.06,fontWeight:FontWeight.w900,letterSpacing:.25)),
          const SizedBox(height:8),const Text('Build smart combos, clear the board and become a block legend.',style:TextStyle(color:Color(0xFFD0D4EA),fontSize:11,height:1.45)),
          const SizedBox(height:18),Row(children:[_collectibleToken(0,24),const SizedBox(width:8),_collectibleToken(1,24),const SizedBox(width:8),_collectibleToken(2,24),const Spacer(),Column(crossAxisAlignment:CrossAxisAlignment.end,children:[const Text('PERSONAL BEST',style:TextStyle(color:Color(0xFFBEC3DE),fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.8)),Text('$best',style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w900))])]),
        ]),
      ])),
      const SizedBox(height:22),Row(children:[const Text('CHOOSE YOUR ADVENTURE',style:TextStyle(fontSize:12,fontWeight:FontWeight.w900,letterSpacing:.85)),const Spacer(),Text('GAME MODES',style:TextStyle(fontSize:8,color:muted,fontWeight:FontWeight.w900,letterSpacing:.8))]),
      const SizedBox(height:11),
      _modeCard('ADVENTURE','Travel through levels and collect rare relics.',Icons.explore_rounded,const Color(0xFF9B83FF),'MISSIONS • LEVEL MAP','CONTINUE JOURNEY',()=>setState(()=>choosingLevels=true)),
      const SizedBox(height:11),
      _modeCard('CLASSIC','Endless block puzzle. Beat your highest score.',Icons.all_inclusive_rounded,const Color(0xFF42D7B2),'ENDLESS • NO TIMER','PLAY NOW',()=>_restart()),
      const SizedBox(height:14),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF151D30),borderRadius:BorderRadius.circular(18),border:Border.all(color:Colors.white.withValues(alpha:.07))),child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:[_featureTag(Icons.wifi_off_rounded,'OFFLINE'),_featureTag(Icons.hourglass_empty_rounded,'NO TIMER'),_featureTag(Icons.grid_4x4_rounded,'8 × 8 GRID')])),
      const SizedBox(height:18),Row(children:[const Text('YOUR TREASURE CHEST',style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,letterSpacing:.8)),const Spacer(),Text('$adventureRewards RELICS EARNED',style:const TextStyle(color:Color(0xFFFFC45C),fontSize:8,fontWeight:FontWeight.w900))]),
      const SizedBox(height:10),Container(padding:const EdgeInsets.symmetric(vertical:14,horizontal:10),decoration:BoxDecoration(color:const Color(0xFF151D30),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFF8D83FF).withValues(alpha:.2))),child:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:List.generate(3,(i)=>Column(children:[_collectibleToken(i,29),const SizedBox(height:6),Text(_collectibleName(i).toUpperCase(),style:TextStyle(color:_collectibleColor(i),fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.6))])))),
    ]))),
  );

  Widget _featureTag(IconData icon, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 13, color: const Color(0xFF9B8CFF)),
    const SizedBox(width: 5),
    Text(label, style: TextStyle(color: muted, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .5)),
  ]);

  Widget _modeCard(String title, String subtitle, IconData icon, Color color, String tag, String action, VoidCallback onTap) =>
    Material(color: panel, borderRadius: BorderRadius.circular(22), child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: .15), panel]),
          border: Border.all(color: color.withValues(alpha: .35)),
        ),
        child: Row(children: [
          Container(width: 56, height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: .95), color.withValues(alpha: .55)]),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: color.withValues(alpha: .24), blurRadius: 13, offset: const Offset(0, 5))],
            ),
            child: Icon(icon, color: Colors.white, size: 29)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tag, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text(subtitle, style: TextStyle(color: muted, fontSize: 11, height: 1.3)),
            const SizedBox(height: 9),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(action, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .7)),
              const SizedBox(width: 5), Icon(Icons.arrow_forward_rounded, size: 13, color: color),
            ]),
          ])),
        ]),
      ),
    ));

  Widget _levelsPage() => Scaffold(
    body: SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconButton(onPressed: () => setState(() => choosingLevels = false), icon: const Icon(Icons.arrow_back_rounded)),
          const Expanded(child: Text('GEM ADVENTURE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: .8))),
          Text('WORLD 01', style: TextStyle(color: muted, fontSize: 8, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 7),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3B3287), Color(0xFF1B2446), Color(0xFF141C31)]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF9D8DFF).withValues(alpha: .4)),
            boxShadow: const [BoxShadow(color: Color(0x332D258A), blurRadius: 18, offset: Offset(0, 7))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('YOUR JOURNEY', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: .6)),
                SizedBox(height: 4),
                Text('Your journey begins with the first gem.', style: TextStyle(color: Color(0xFFD0D2E9), fontSize: 9)),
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
              valueColor: const AlwaysStoppedAnimation(Color(0xFF68E0BE)),
            )),
            const SizedBox(height: 7),
            Text('$adventureRewards relic rewards collected', style: const TextStyle(color: Color(0xFFBFB6FF), fontSize: 9, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          const Text('CHOOSE YOUR LEVEL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: .8)),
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
            final tint = locked ? const Color(0xFF65708B) : (complete ? const Color(0xFF45D7B1) : const Color(0xFF9B8CFF));
            return Material(color: Colors.transparent, child: InkWell(
              onTap: locked ? null : () => _restart(adventureMode: true, adventureLevel: number),
              borderRadius: BorderRadius.circular(17),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: locked ? [const Color(0xFF20283A), const Color(0xFF151C2B)] : [tint.withValues(alpha: .28), const Color(0xFF171F33)]),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: tint.withValues(alpha: locked ? .16 : .55), width: locked ? 1 : 1.4),
                  boxShadow: locked ? [] : [BoxShadow(color: tint.withValues(alpha: .12), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(locked ? Icons.lock_rounded : (complete ? Icons.stars_rounded : Icons.diamond_rounded), color: tint, size: 23),
                  const SizedBox(height: 4),
                  Text('$number', style: TextStyle(fontWeight: FontWeight.w900, color: locked ? muted : Colors.white, fontSize: 16)),
                  Text(complete ? 'CLEARED' : (locked ? 'LOCKED' : 'PLAY'), style: TextStyle(fontSize: 7, color: tint, fontWeight: FontWeight.w900, letterSpacing: .5)),
                ]),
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
      body:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(14,8,14,10),child:Column(children:[
        _header(),
        if(tab==0)...[
          const SizedBox(height:6),
          if(adventure)Row(children:[const Icon(Icons.flag_rounded,color:Color(0xFFFFC45C),size:16),const SizedBox(width:5),Text('ADVENTURE  •  LEVEL $level',style:const TextStyle(color:Color(0xFFFFD477),fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.8)),const Spacer(),Text('COLLECT ALL 3 RELICS',style:TextStyle(color:muted,fontSize:8,fontWeight:FontWeight.w800))]) else if(daily)const Text('DAILY CHALLENGE',style:TextStyle(color:Color(0xFFFFD477),fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.8)),
          const SizedBox(height:5),_stats(),if(adventure)...[_objectiveHud(),const SizedBox(height:4)],const SizedBox(height:5),
          Expanded(flex: 10,child:_board()),const SizedBox(height:5),_tray(),const SizedBox(height:5),_actions(),
        ] else Expanded(child:_page()),
      ]))),
      bottomNavigationBar:NavigationBar(height:66,backgroundColor:const Color(0xFF101729),indicatorColor:const Color(0xFF7768ED).withValues(alpha:.25),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[
        NavigationDestination(icon:Icon(Icons.grid_4x4_rounded),label:'Play'),
        NavigationDestination(icon:Icon(Icons.calendar_today_rounded),label:'Daily'),
        NavigationDestination(icon:Icon(Icons.emoji_events_rounded),label:'Scores'),
        NavigationDestination(icon:Icon(Icons.person_rounded),label:'Profile'),
      ]),
    );
    return PopScope<Object?>(canPop:false,onPopInvokedWithResult:(didPop,result){if(!didPop){if(tab!=0)setState(()=>tab=0);else _exitToMenu();}},child:Stack(key:_gameStackKey,clipBehavior:Clip.none,children:[content,if(paused||over)_overlay(),for(final flight in _gemFlights)_GemFlightEffect(key:ValueKey(flight.id),flight:flight,onComplete:()=>_removeGemFlight(flight.id))]));
  }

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
                          color: const [Color(0xFFFF527A), Color(0xFF42D8FF), Color(0xFFB5A7FF)][widget.flight.item].withValues(alpha: .7),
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
    final colors = const [
      [Color(0xFFFFB0C2), Color(0xFFFF376D), Color(0xFF8C123F)],
      [Color(0xFFE6FFFF), Color(0xFF42D8FF), Color(0xFF1262C7)],
      [Color(0xFFDAD5FF), Color(0xFF625A8C), Color(0xFF17152B)],
    ][item];
    final points = item == 0
      ? [Offset(w*.5,h*.04),Offset(w*.91,h*.31),Offset(w*.78,h*.76),Offset(w*.5,h*.98),Offset(w*.22,h*.76),Offset(w*.09,h*.31)]
      : item == 1
      ? [Offset(w*.12,h*.28),Offset(w*.32,h*.06),Offset(w*.68,h*.06),Offset(w*.88,h*.28),Offset(w*.5,h*.96)]
      : [Offset(w*.28,h*.04),Offset(w*.74,h*.12),Offset(w*.98,h*.48),Offset(w*.76,h*.86),Offset(w*.35,h*.98),Offset(w*.04,h*.62)];
    final path = Path()..moveTo(points.first.dx,points.first.dy);
    for(final p in points.skip(1)) { path.lineTo(p.dx,p.dy); }
    path.close();
    final fill = Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:colors).createShader(Offset.zero & size);
    canvas.drawPath(path,fill);
    canvas.drawPath(path,Paint()..style=PaintingStyle.stroke..strokeWidth=1.5..color=Colors.white.withValues(alpha:.8));
    final facet=Paint()..style=PaintingStyle.stroke..strokeWidth=1.1..color=Colors.white.withValues(alpha:.62);
    if(item==0) {
      canvas.drawLine(Offset(w*.5,h*.04),Offset(w*.5,h*.98),facet);
      canvas.drawLine(Offset(w*.09,h*.31),Offset(w*.5,h*.47),facet);
      canvas.drawLine(Offset(w*.91,h*.31),Offset(w*.5,h*.47),facet);
      canvas.drawLine(Offset(w*.22,h*.76),Offset(w*.5,h*.47),facet);
      canvas.drawLine(Offset(w*.78,h*.76),Offset(w*.5,h*.47),facet);
    } else if(item==1) {
      canvas.drawLine(Offset(w*.12,h*.28),Offset(w*.5,h*.96),facet);
      canvas.drawLine(Offset(w*.88,h*.28),Offset(w*.5,h*.96),facet);
      canvas.drawLine(Offset(w*.32,h*.06),Offset(w*.5,h*.42),facet);
      canvas.drawLine(Offset(w*.68,h*.06),Offset(w*.5,h*.42),facet);
      canvas.drawLine(Offset(w*.12,h*.28),Offset(w*.88,h*.28),facet);
    } else {
      canvas.drawLine(Offset(w*.28,h*.04),Offset(w*.54,h*.48),facet);
      canvas.drawLine(Offset(w*.74,h*.12),Offset(w*.54,h*.48),facet);
      canvas.drawLine(Offset(w*.98,h*.48),Offset(w*.54,h*.48),facet);
      canvas.drawLine(Offset(w*.76,h*.86),Offset(w*.54,h*.48),facet);
      canvas.drawLine(Offset(w*.35,h*.98),Offset(w*.54,h*.48),facet);
      canvas.drawLine(Offset(w*.04,h*.62),Offset(w*.54,h*.48),facet);
      canvas.drawLine(Offset(w*.28,h*.04),Offset(w*.35,h*.98),facet);
    }
    canvas.drawCircle(Offset(w*.31,h*.22),w*.055,Paint()..color=Colors.white.withValues(alpha:.9));
  }

  @override
  bool shouldRepaint(covariant _GemTokenPainter oldDelegate) => oldDelegate.item != item;
}

class GridPainter extends CustomPainter{
  GridPainter({required this.board,required this.dark});
  final List<List<int>> board;final bool dark;
  @override
  void paint(Canvas canvas,Size size){
    final cell=size.width/8;final empty=Paint()..color=(dark?const Color(0xFF1B1F2D):const Color(0xFFE5E8F2));
    final border=Paint()..color=(dark?const Color(0xFF303548):const Color(0xFFD0D5E3))..style=PaintingStyle.stroke..strokeWidth=.6;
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
