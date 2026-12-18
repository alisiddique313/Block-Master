import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_master/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('opens directly on Adventure and Classic mode selection', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();

    expect(find.text('BLOCK MASTER'), findsWidgets);
    expect(find.text('ADVENTURE'), findsOneWidget);
    expect(find.text('CLASSIC'), findsOneWidget);
    expect(find.text('START'), findsNothing);

    await tester.tap(find.text('ADVENTURE'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR JOURNEY'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.text('LOCKED'), findsWidgets);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Classic mode starts the puzzle and pause overlay resumes', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('CLASSIC'));
    await tester.pumpAndSettle();
    expect(find.text('SCORE'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
    expect(find.text('COMBO'), findsOneWidget);
    expect(find.text('RESTART'), findsOneWidget);
    expect(find.text('PAUSE'), findsOneWidget);
    expect(find.text('TOUCH & DRAG'), findsOneWidget);
    expect(find.byType(Draggable<int>), findsNWidgets(3));

    final block = find.byType(Draggable<int>).first;
    final board = find.byType(DragTarget<int>);
    await tester.drag(block, tester.getCenter(board) - tester.getCenter(block));
    await tester.pumpAndSettle();
    // Dropping at the board center must actually fill its center cell.
    final centerCell = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('board-cell-36')),
    );
    final centerDecoration = centerCell.decoration! as BoxDecoration;
    expect(palette, contains(centerDecoration.color));

    await tester.tap(find.text('PAUSE'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsNothing);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Adventure level starts with three collectible objectives', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADVENTURE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();

    expect(find.text('0/5'), findsNWidgets(3));
    expect(find.text('SCORE'), findsOneWidget);
    expect(find.byTooltip('Audio settings'), findsOneWidget);
    await tester.tap(find.byTooltip('Audio settings'));
    await tester.pumpAndSettle();
    expect(find.text('Background music'), findsOneWidget);
    expect(find.text('Sound effects'), findsOneWidget);
    expect(find.text('Voice announcements'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

}
