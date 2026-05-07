import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:beresnow_app/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const BeresNowApp());
    await tester.pumpAndSettle();
    
    // Verify that the app loaded successfully by checking for no exceptions.
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
