import 'package:flutter_test/flutter_test.dart';
import 'package:run_to_claim/app.dart';

void main() {
  testWidgets('App initializes and launches welcome screen smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const RunToClaimApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('Run'), findsWidgets);
  });
}
