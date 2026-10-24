import 'package:bday_reminder/screens/about_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('«О программе» показывает автора и возможности', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    expect(find.text('Возможности'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('lKAA'), 200);
    expect(find.text('lKAA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('30 нажатий на автора показывают полное имя', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.scrollUntilVisible(find.text('lKAA'), 200);
    // Докручиваем до конца, чтобы строка автора была видна целиком.
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    for (var i = 0; i < 29; i++) {
      await tester.tap(find.text('lKAA'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Автор приложения:'), findsNothing);
    await tester.tap(find.text('lKAA'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Автор приложения:'), findsOneWidget);

    // 31-е нажатие (мимо окна) и «назад» окно не закрывают — только OK.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.textContaining('Автор приложения:'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('Автор приложения:'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Автор приложения:'), findsNothing);
  });
}
