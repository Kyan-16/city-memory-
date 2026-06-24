// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can use WidgetTester to find child widgets in the widget tree,
// read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:city_memory_app/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Build our app with Riverpod provider scope and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: CityMemoryApp()));

    // Wait for the app to settle
    await tester.pumpAndSettle();

    // Verify that the app launches (LoginScreen should show)
    // Check for login page elements
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
