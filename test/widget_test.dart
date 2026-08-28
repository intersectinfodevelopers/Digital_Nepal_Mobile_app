import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platform_mobile/core/di/injection.dart';
import 'package:platform_mobile/features/auth/presentation/screens/login_screen.dart';

void main() {
  setUpAll(configureDependencies);

  testWidgets('Login screen renders with its untouched layout',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Digital Nepal'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
  });
}
