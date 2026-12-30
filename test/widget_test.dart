import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_master/features/progression/progress_store.dart';
import 'package:block_master/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('animated splash gathers four scattered blocks into the logo',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pump();

    expect(find.byKey(const ValueKey('splash-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-block-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-block-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-block-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-block-3')), findsOneWidget);
    expect(find.text('BLOCK MASTER'), findsOneWidget);
    expect(find.text('Classic'), findsNothing);

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('splash-screen')), findsNothing);
    expect(find.text('Classic'), findsOneWidget);
    expect(find.text('Adventure'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('mode-classic-button')),
            matching: find.byWidgetPredicate(
                (widget) => widget.runtimeType.toString() == 'Icon')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('mode-adventure-button')),
            matching: find.byWidgetPredicate(
                (widget) => widget.runtimeType.toString() == 'Icon')),
        findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('opens directly on Adventure and Classic mode selection',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();

    expect(find.text('BLOCK MASTER'), findsWidgets);
    expect(find.text('Adventure'), findsOneWidget);
    expect(find.text('Classic'), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-adventure-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-classic-button')), findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('mode-adventure-button')),
            matching: find.byWidgetPredicate(
                (widget) => widget.runtimeType.toString() == 'Icon')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('mode-classic-button')),
            matching: find.byWidgetPredicate(
                (widget) => widget.runtimeType.toString() == 'Icon')),
        findsOneWidget);
    expect(find.text('START'), findsNothing);

    await tester.tap(find.text('Adventure'));
    await tester.pumpAndSettle();
    expect(find.text('Adventure Mode'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.text('LOCKED'), findsWidgets);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Classic mode starts the puzzle and pause overlay resumes',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(find.text('SCORE'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
    expect(find.text('COMBO'), findsOneWidget);
    expect(find.text('RESTART'), findsOneWidget);
    expect(find.text('PAUSE'), findsOneWidget);
    expect(
        find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == 'NavigationBar'),
        findsNothing);
    expect(find.text('TOUCH & DRAG'), findsOneWidget);
    expect(find.text('Drag a block onto the glowing board'), findsOneWidget);
    expect(find.byKey(const ValueKey('tray-piece-0')), findsOneWidget);

    final block = find.byKey(const ValueKey('tray-piece-0'));
    final firstBlockCell = find
        .descendant(
          of: block,
          matching: find.byWidgetPredicate((widget) {
            if (widget is! Container || widget.decoration is! BoxDecoration) {
              return false;
            }
            final decoration = widget.decoration! as BoxDecoration;
            return decoration.gradient != null ||
                palette.contains(decoration.color);
          }),
        )
        .first;
    final targetCell = find.byKey(const ValueKey('board-cell-36'));
    final drag = await tester.startGesture(tester.getCenter(firstBlockCell));
    // The in-game drag preview is intentionally lifted 72 logical pixels
    // above the finger. Move the finger below the target so the visible
    // preview's grabbed cell aligns with the target board cell.
    await drag.moveTo(tester.getCenter(targetCell) + const Offset(0, 72));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();

    // A successful drag must place the piece on the board. The piece origin
    // can differ from the pointer cell because the grabbed cell is the anchor.
    final occupiedCells = List.generate(64, (index) {
      final cell = tester.widget<AnimatedContainer>(
        find.byKey(ValueKey('board-cell-$index')),
      );
      final decoration = cell.decoration! as BoxDecoration;
      return palette.contains(decoration.color);
    }).where((occupied) => occupied).length;
    expect(
      occupiedCells,
      greaterThan(0),
      reason: 'Dragging a tray piece onto the board should place its cells.',
    );
    final droppedCell = tester.widget<AnimatedContainer>(targetCell);
    final droppedDecoration = droppedCell.decoration! as BoxDecoration;
    expect(
      palette.contains(droppedDecoration.color),
      isTrue,
      reason:
          'The exact board cell under the grabbed block must be occupied after drop.',
    );

    await tester.tap(find.text('PAUSE'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsNothing);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Classic mode supports tap-select and tap-to-place',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tray-piece-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('board-cell-0')));
    await tester.pumpAndSettle();
    // Placement, score-popup and celebration timers must complete before dispose.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    final occupiedCells = List.generate(64, (index) {
      final cell = tester.widget<AnimatedContainer>(
        find.byKey(ValueKey('board-cell-$index')),
      );
      final decoration = cell.decoration! as BoxDecoration;
      return decoration.color != null && palette.contains(decoration.color);
    }).where((occupied) => occupied).length;
    expect(
      occupiedCells,
      greaterThan(0),
      reason: 'Tapping a tray piece and an empty board cell should place it.',
    );

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Adventure level starts with level collectible objectives',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adventure'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();

    expect(find.text('0/5'), findsNothing);
    expect(
        find.byKey(const ValueKey('objective-remaining-0-10')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('objective-remaining-1-12')), findsOneWidget);
    expect(find.text('RUBY'), findsOneWidget);
    expect(find.text('AMBER'), findsOneWidget);
    expect(find.text('SAPPHIRE'), findsNothing);
    // Adventure gem cells render as grey stones rather than candy blocks.
    final seededRelicCell = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('board-cell-1')),
    );
    expect((seededRelicCell.decoration! as BoxDecoration).color, stoneGray);
    expect(find.text('SCORE'), findsOneWidget);
    expect(
        find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == 'NavigationBar'),
        findsNothing);
    expect(find.byTooltip('Audio settings'), findsOneWidget);
    await tester.tap(find.byTooltip('Audio settings'));
    await tester.pumpAndSettle();
    expect(find.text('Sound effects'), findsOneWidget);
    expect(find.text('Voice callouts'), findsNothing);
    expect(find.text('Background music'), findsNothing);

    final switches = find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == 'Switch',
    );
    expect(switches, findsOneWidget);
    await tester.tap(switches);
    await tester.pumpAndSettle();

    final store = ProgressStore();
    final snapshot = await store.load();
    expect(snapshot.effectsEnabled, isFalse);
    expect(snapshot.musicEnabled, isFalse);
    expect(snapshot.voiceEnabled, isFalse);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
