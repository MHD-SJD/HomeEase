import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service_provider/main.dart';
import 'package:service_provider/routers/app_routes.dart';
import 'package:service_provider/pages/signup_page.dart';

void main() {
  testWidgets('Login route displays credentials and registration link', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.login));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Register Now'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Login registration link opens the partner signup form', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.login));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Register Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register Now'));
    await tester.pumpAndSettle();
    expect(find.byType(SignupPage), findsOneWidget);
    expect(find.text('Join as Service Partner'), findsOneWidget);
    expect(find.text('Register as Partner'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Provider navigation opens Jobs marketplace and Services posts', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.home));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jobs').last);
    await tester.pumpAndSettle();
    expect(find.text('Job marketplace'), findsOneWidget);
    expect(find.byKey(const ValueKey('jobs-section-Pending')), findsOneWidget);
    expect(find.byKey(const ValueKey('jobs-section-Approved')), findsOneWidget);
    await tester.tap(find.text('Services').last);
    await tester.pumpAndSettle();
    expect(find.text('My Posts'), findsOneWidget);
    expect(find.text('Publish Post'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
