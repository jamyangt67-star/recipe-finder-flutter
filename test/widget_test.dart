import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/main.dart';

void main() {
  testWidgets('Recipe Finder home screen test',
      (WidgetTester tester) async {

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(),
      ),
    );

    // Check application title
    expect(find.text('Recipe Finder'), findsOneWidget);

    // Check welcome message
    expect(find.text('What can I cook today?'), findsOneWidget);

    // Check pantry button
    expect(find.text('My Pantry'), findsOneWidget);

    // Check recipe button
    expect(find.text('Find Recipes'), findsOneWidget);
  });
}