import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_master/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows the Block Master game screen', (tester) async {
    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    expect(find.text('BLOCK MASTER'), findsOneWidget);
    expect(find.text('SCORE'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
    expect(find.text('COMBO'), findsOneWidget);
    expect(find.text('RESTART'), findsOneWidget);
    expect(find.text('PAUSE'), findsOneWidget);
  });

  testWidgets('pause overlay resumes the game', (tester) async {
    await tester.pumpWidget(const BlockMasterApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('PAUSE'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pumpAndSettle();
    expect(find.text('GAME PAUSED'), findsNothing);
  });
}
