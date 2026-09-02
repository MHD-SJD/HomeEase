// Basic Flutter widget smoke test for CareConnect app.

import 'package:flutter_test/flutter_test.dart';

import 'package:caregiving/main.dart';

void main() {
  testWidgets('App smoke test - renders without crashing',
      (WidgetTester tester) async {
    // Build the app and trigger a frame.
    await tester.pumpWidget(const CareConnectApp());

    // Verify the app renders without throwing an error.
    expect(tester.takeException(), isNull);
  });
}
