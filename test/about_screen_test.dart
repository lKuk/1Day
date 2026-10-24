import 'package:bday_reminder/screens/about_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('«О программе» показывает автора и возможности', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    expect(find.text('Возможности'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('lkaa'), 200);
    expect(find.text('lkaa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
