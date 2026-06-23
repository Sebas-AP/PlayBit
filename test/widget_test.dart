import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reproductor/main.dart';

void main() {
  testWidgets('App boot smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: RetroApp(),
      ),
    );

    // Verify that the login screen is loaded and title is shown.
    expect(find.text('RETROAMP 95'), findsOneWidget);
  });
}
