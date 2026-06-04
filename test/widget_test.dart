import 'package:flutter_test/flutter_test.dart';
import 'package:stanes_activity_hub/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const StanesActivityHub());
    expect(find.byType(StanesActivityHub), findsOneWidget);
  });
}
