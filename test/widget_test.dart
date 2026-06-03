import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowcore/main.dart';

void main() {
  testWidgets('FlowCore App Launch Smoke Test', (WidgetTester tester) async {
    // Build our app under ProviderScope and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: FlowCoreApp(),
      ),
    );

    // Verify that the root app loads (which should begin loading the splash screen)
    expect(find.byType(FlowCoreApp), findsOneWidget);
  });
}
