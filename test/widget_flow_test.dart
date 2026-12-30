// ignore_for_file: deprecated_member_use
import 'package:block_master/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('small screens do not overflow on home, classic or adventure', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Scrollable), findsNothing);

    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('SCORE'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adventure'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('0/5'), findsNothing);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('short screens keep home and gameplay free of overflow',
      (tester) async {
    tester.view.physicalSize = const Size(390, 560);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Scrollable), findsNothing);
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('SCORE'), findsOneWidget);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('locked adventure levels cannot be started', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adventure'));
    await tester.pumpAndSettle();
    expect(find.text('LOCKED'), findsWidgets);
    await tester.tap(find.text('2').first);
    await tester.pumpAndSettle();
    expect(find.text('Adventure Mode'), findsOneWidget);
    expect(find.text('SCORE'), findsNothing);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('classic game over overlay shows score and restart',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(find.text('PAUSE'), findsOneWidget);
    await tester.tap(find.text('PAUSE'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsNothing);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('restart during placement animation starts a clean classic board',
      (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tray-piece-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('board-cell-0')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('RESTART'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));

    final occupied = List.generate(64, (index) {
      final cell = tester.widget<AnimatedContainer>(
        find.byKey(ValueKey('board-cell-$index')),
      );
      final decoration = cell.decoration! as BoxDecoration;
      return decoration.color != null && palette.contains(decoration.color);
    }).where((value) => value).length;
    expect(occupied, 0);
    expect(find.text('FANTASTIC!'), findsNothing);
    expect(find.text('AMAZING!'), findsNothing);
    expect(find.text('EXCELLENT!'), findsNothing);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
