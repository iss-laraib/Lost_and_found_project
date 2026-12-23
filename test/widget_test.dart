import 'package:campus_find/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Pill shows its text', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Pill('Available'))));
    expect(find.text('Available'), findsOneWidget);
  });
}
