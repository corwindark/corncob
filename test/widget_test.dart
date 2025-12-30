import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:corncob/main.dart';

void main() {
  testWidgets('App should launch', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: CorncobApp(),
      ),
    );

    // Verify the app launches with the day view
    expect(find.text('Today'), findsOneWidget);
  });
}
