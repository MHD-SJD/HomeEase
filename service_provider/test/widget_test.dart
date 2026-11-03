import 'package:flutter_test/flutter_test.dart';

import 'package:service_provider/main.dart';
import 'package:service_provider/routers/app_routes.dart';

void main() {
  testWidgets('Login page displays required fields and elements', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the login page elements exist.
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });

  testWidgets('Navigation from Login to Signup page works', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Ensure 'Sign Up' is visible within SingleChildScrollView
    final signUpFinder = find.text('Sign Up');
    await tester.ensureVisible(signUpFinder);
    await tester.pumpAndSettle();

    // Tap on 'Sign Up'
    await tester.tap(signUpFinder);
    await tester.pumpAndSettle();

    // Verify we are on the Signup page
    expect(find.text('Join as Service Provider'), findsOneWidget);
    expect(find.text('Register as Provider'), findsOneWidget);
  });

  testWidgets('Bottom navigation bar switches tabs on Home Page', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.home));

    // Verify Home tab is active
    expect(find.text('Performance Overview'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);

    // Tap on Bookings tab
    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();

    // Verify Bookings tab content appears
    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.text('Robert Langdon'), findsOneWidget);

    // Tap on Messages tab
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();

    // Verify Messages tab content appears
    expect(find.text('Client Messages'), findsOneWidget);
    expect(find.text('Sarah Jenkins'), findsOneWidget);
  });
}
