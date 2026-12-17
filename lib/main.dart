// Flutter Material remains the app's UI entry point; silence SDK deprecation metadata and style-only flow lint until upstream migration is stable.
// ignore_for_file: deprecated_member_use, curly_braces_in_flow_control_structures

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    darkTheme: ThemeData(brightness: Brightness.dark, colorScheme: ColorScheme.fromSeed(seedColor: palette[0], brightness: Brightness.dark), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFF10121B)),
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
  final shapes = <List<math.Point<int>>>[
    [const math.Point(0,0)], [const math.Point(0,0),const math.Point(1,0)], [const math.Point(0,0),const math.Point(0,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0)], [const math.Point(0,0),const math.Point(0,1),const math.Point(0,2)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(0,1),const math.Point(1,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(1,1)],
    [const math.Point(1,0),const math.Point(0,1),const math.Point(1,1),const math.Point(2,1)],
    [const math.Point(0,0),const math.Point(0,1),const math.Point(1,1),const math.Point(2,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(1,1),const math.Point(2,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(3,0)],
    [const math.Point(0,0),const math.Point(0,1),const math.Point(0,2),const math.Point(0,3)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(0,1),const math.Point(1,1),const math.Point(2,1)],
    [const math.Point(0,0),const math.Point(1,0),const math.Point(2,0),const math.Point(1,1),const math.Point(1,2)],
  ];
  List<List<int>> board = List.generate(n, (_) => List.filled(n, -1));
  List<List<math.Point<int>>> pieces = [];
  List<int> colors = [];
  List<int> scores = [];
  int score = 0, best = 0, combo = 0, tab = 0, dailyTarget = 1200;
  bool paused = false, over = false, sound = true, daily = false;
  int? selected;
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
    if (mounted) setState(_newPieces);
  }
  void _beep() { if (sound) SystemSound.play(SystemSoundType.click); HapticFeedback.selectionClick(); }
  void _newPieces() {
    pieces = List.generate(3, (_) => shapes[random.nextInt(shapes.length)]);
    colors = List.generate(3, (_) => random.nextInt(palette.length));
  }
  void _restart({bool challenge = false}) {
    setState(() {
      board = List.generate(n, (_) => List.filled(n, -1)); score = 0; combo = 0;
      paused = false; over = false; daily = challenge; dailyTarget = 1200 + (DateTime.now().day % 5) * 200;
      selected = null; _newPieces(); tab = 0;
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
    if (!_fits(shape,row,col)) { _beep(); return; }
    setState(() {
      for (final p in shape) { board[row+p.y][col+p.x] = colors[index]; }
      score += shape.length * 10;
      final rows = [for (var r=0;r<n;r++) if (board[r].every((v)=>v>=0)) r];
      final cols = [for (var c=0;c<n;c++) if (List.generate(n,(r)=>board[r][c]).every((v)=>v>=0)) c];
      final cleared = rows.length + cols.length;
      if (cleared > 0) {
        combo++;
        score += cleared * 100 + (cleared > 1 ? cleared * 50 : 0) + (combo > 1 ? combo * 25 : 0);
        for (final r in rows) { for (var c=0;c<n;c++) { board[r][c] = -1; } }
        for (final c in cols) { for (var r=0;r<n;r++) { board[r][c] = -1; } }
      } else { combo = 0; }
      pieces[index] = [];
      selected = null;
      if (pieces.every((p)=>p.isEmpty)) _newPieces();
      if (score > best) { best = score; prefs?.setInt('best',best); }
      if ((daily && score >= dailyTarget) || !_hasMove()) _finish();
    });
    _beep();
  }
  void _finish() {
    over = true; scores.add(score); scores.sort((a,b)=>b.compareTo(a));
    if (scores.length > 10) scores = scores.take(10).toList();
    prefs?.setStringList('scores',scores.map((e)=>'$e').toList());
  }
  void _showScores() => showModalBottomSheet<void>(
    context: context, backgroundColor: panel,
    builder: (context)=>SafeArea(child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('YOUR TOP SCORES',style: TextStyle(fontWeight: FontWeight.w900,letterSpacing: 1.5)),
      const SizedBox(height: 12),
      if (scores.isEmpty) const Text('Play a game to add your first score.'),
      for (var i=0;i<scores.length;i++) ListTile(leading: CircleAvatar(backgroundColor: palette[i%palette.length],child: Text('${i+1}',style: const TextStyle(color: Colors.white))),title: Text('${scores[i]} points'),trailing: i==0 ? const Icon(Icons.emoji_events,color: Color(0xFFFFB547)) : null),
    ]))),
  );

  Widget _header() => Row(children: [
    Container(width:44,height:44,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF8178FF),Color(0xFF554BDA)]),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.grid_view_rounded,color:Colors.white)),
    const SizedBox(width:10),const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('BLOCK MASTER',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.3)),Text('PUZZLE • RELAX • REPEAT',style:TextStyle(fontSize:9,letterSpacing:1.1))]),
    const Spacer(),IconButton(onPressed:()=>setState(()=>sound=!sound),icon:Icon(sound?Icons.volume_up:Icons.volume_off)),IconButton(onPressed:widget.onTheme,icon:Icon(isDark?Icons.light_mode:Icons.dark_mode)),
  ]);
  Widget _stats() => Row(children:[
    _stat('SCORE','$score',Icons.bolt,palette[0]),const SizedBox(width:8),
    _stat('BEST','$best',Icons.emoji_events,palette[1]),const SizedBox(width:8),
    _stat('COMBO','x$combo',Icons.local_fire_department,palette[3]),
  ]);
  Widget _stat(String label,String value,IconData icon,Color color)=>Expanded(child:Container(padding:const EdgeInsets.symmetric(vertical:11),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(15),border:Border.all(color:color.withValues(alpha:.2))),child:Column(children:[
    Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,size:13,color:color),const SizedBox(width:4),Text(label,style:TextStyle(fontSize:9,color:muted,fontWeight:FontWeight.bold))]),
    const SizedBox(height:4),Text(value,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w900)),
  ])));
  Widget _board()=>LayoutBuilder(builder:(context,box){
    final side=box.maxWidth < box.maxHeight ? box.maxWidth : box.maxHeight;
    return Center(child:SizedBox(width:side,height:side,child:GestureDetector(
      onTapDown:(d){if(selected==null||paused||over)return;final cell=side/8;_place(selected!,(d.localPosition.dy/cell).floor(),(d.localPosition.dx/cell).floor());},
      child:DragTarget<int>(
        onAcceptWithDetails:(d){final cell=side/8;final local=(context.findRenderObject() as RenderBox).globalToLocal(d.offset);_place(d.data,(local.dy/cell).floor(),(local.dx/cell).floor());},
        builder:(context,candidates,rejected)=>GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8, crossAxisSpacing: 3, mainAxisSpacing: 3),
          itemCount: 64,
          itemBuilder: (context, index) {
            final value = board[index ~/ 8][index % 8];
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: value >= 0 ? palette[value] : (isDark ? const Color(0xFF1B1F2D) : const Color(0xFFE5E8F2)),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: isDark ? const Color(0xFF303548) : const Color(0xFFD0D5E3), width: .6),
              ),
            );
          },
        ),
      ),
    )));
  });
  Widget _tray()=>Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(18)),child:Column(children:[
    Row(children:[Text('YOUR BLOCKS',style:TextStyle(color:muted,fontSize:10,fontWeight:FontWeight.bold,letterSpacing:1.3)),const Spacer(),Text('DRAG OR TAP A BLOCK',style:TextStyle(color:muted,fontSize:9))]),
    const SizedBox(height:10),Row(children:List.generate(3,(i)=>Expanded(child:Center(child:pieces.length<=i||pieces[i].isEmpty?const SizedBox(height:64):Draggable<int>(
      data:i,onDragStarted:()=>setState(()=>selected=i),onDragEnd:(_)=>setState(()=>selected=null),
      feedback:Material(color:Colors.transparent,child:_piece(pieces[i],palette[colors[i]],18)),
      child:GestureDetector(onTap:()=>setState(()=>selected=i),child:Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(10),border:Border.all(color:selected==i?palette[colors[i]]:Colors.transparent,width:1.5)),child:_piece(pieces[i],palette[colors[i]],14))),
    ))))),
  ]));
  Widget _piece(List<math.Point<int>> shape,Color color,double unit){
    final w=(shape.map((p)=>p.x).reduce((a, b) => a > b ? a : b)+1)*unit,h=(shape.map((p)=>p.y).reduce((a, b) => a > b ? a : b)+1)*unit;
    return SizedBox(width:w,height:h,child:Stack(children:shape.map((p)=>Positioned(left:p.x*unit,top:p.y*unit,child:Container(width:unit-2,height:unit-2,decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(4))))).toList()));
  }
  Widget _actions()=>Row(children:[
    Expanded(child:OutlinedButton.icon(onPressed:()=>_restart(),icon:const Icon(Icons.refresh),label:const Text('RESTART'))),
    const SizedBox(width:10),Expanded(child:FilledButton.icon(onPressed:()=>setState(()=>paused=!paused),icon:const Icon(Icons.pause),label:const Text('PAUSE'))),
  ]);
  Widget _page(){
    if(tab==1)return Center(child:Container(width:double.infinity,padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(24)),child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.calendar_month,size:48,color:Color(0xFF8178FF)),const SizedBox(height:12),
      const Text('DAILY CHALLENGE',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),const SizedBox(height:8),
      Text('Reach $dailyTarget points in today’s challenge.',textAlign:TextAlign.center,style:TextStyle(color:muted)),
      const SizedBox(height:12),Text('${DateTime.now().day} / ${DateTime.now().month} / ${DateTime.now().year}',style:TextStyle(color:muted)),
      const SizedBox(height:16),FilledButton.icon(onPressed:()=>_restart(challenge:true),icon:const Icon(Icons.play_arrow),label:const Text('PLAY DAILY CHALLENGE')),
    ])));
    return Center(child:Container(width:double.infinity,padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(24)),child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.emoji_events,size:48,color:Color(0xFFFFB547)),const SizedBox(height:10),
      const Text('LOCAL LEADERBOARD',style:TextStyle(fontWeight:FontWeight.w900,fontSize:19)),
      if(scores.isEmpty)Padding(padding:const EdgeInsets.all(16),child:Text('Your best 10 runs will appear here.',style:TextStyle(color:muted))),
      for(var i=0;i<scores.length;i++)ListTile(dense:true,leading:CircleAvatar(backgroundColor:palette[i%palette.length],child:Text('${i+1}',style:const TextStyle(color:Colors.white))),title:Text('${scores[i]} points')),
      TextButton(onPressed:_showScores,child:const Text('VIEW SCORES')),
    ])));
  }
  Widget _overlay()=>Positioned.fill(child:ColoredBox(color:Colors.black.withValues(alpha:.72),child:Center(child:Container(margin:const EdgeInsets.all(28),padding:const EdgeInsets.all(25),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(26)),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Icon(over?Icons.emoji_events:Icons.pause_circle_filled,size:54,color:over?const Color(0xFFFFB547):palette[0]),const SizedBox(height:12),
    Text(over?(daily&&score>=dailyTarget?'CHALLENGE COMPLETE':'GAME OVER'):'GAME PAUSED',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:21)),
    const SizedBox(height:8),Text(over?'Your score: $score':'Your board is waiting.',style:TextStyle(color:muted)),
    const SizedBox(height:20),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>over?_restart():setState(()=>paused=false),icon:Icon(over?Icons.replay:Icons.play_arrow),label:Text(over?'PLAY AGAIN':'RESUME'))),
    if(over)TextButton(onPressed:()=>setState(()=>tab=2),child:const Text('VIEW LEADERBOARD')),
  ])))));
  @override
  Widget build(BuildContext context){
    final content=Scaffold(body:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(16,10,16,12),child:Column(children:[
      _header(),if(tab==0)...[const SizedBox(height:16),_stats(),const SizedBox(height:14),Expanded(child:_board()),const SizedBox(height:12),_tray(),const SizedBox(height:10),_actions()]else Expanded(child:_page()),
    ]))),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[
      NavigationDestination(icon:Icon(Icons.grid_4x4),label:'Play'),NavigationDestination(icon:Icon(Icons.calendar_today),label:'Daily'),NavigationDestination(icon:Icon(Icons.emoji_events),label:'Scores'),
    ]));
    return Stack(children:[content,if(paused||over)_overlay()]);
  }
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
