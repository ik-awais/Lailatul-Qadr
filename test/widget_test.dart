import 'package:flutter_test/flutter_test.dart';
import 'package:lailaturqadr/main.dart';

void main() {
  testWidgets('home dashboard renders the brand and prayer tracker', (
    tester,
  ) async {
    await tester.pumpWidget(const LailaturQadrApp());

    expect(find.text('LAILATUR QADR'), findsWidgets);
    expect(find.text('Assalamu Alaikum,'), findsOneWidget);
    expect(find.text("TODAY'S PRAYERS"), findsOneWidget);
    expect(find.text('Fajr'), findsOneWidget);
  });

  testWidgets('prayer tile updates the daily completion count', (tester) async {
    await tester.pumpWidget(const LailaturQadrApp());

    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 5 completed'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
  });
}
