import 'package:flutter_test/flutter_test.dart';
import 'package:platform_mobile/app/app.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('App renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Platform Mobile'), findsOneWidget);
  });
}
