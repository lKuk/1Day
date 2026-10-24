import 'dart:io';

import 'package:bday_reminder/models/settings.dart';
import 'package:bday_reminder/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('bday_test');
    // path_provider в тестах — временная папка.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => dir.path);
  });

  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows может ещё держать файл — временная папка удалится системой.
    }
  });

  testWidgets('смена заголовка списка сохраняется без ошибок', (tester) async {
    AppSettings? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await Navigator.push<AppSettings>(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      const SettingsScreen(settings: AppSettings()))),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Заголовок списка'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Семья');
    await tester.tap(find.text('Сохранить'));
    // Окно закрывается с анимацией — здесь раньше падало.
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Запись settings.json — настоящий ввод-вывод в несколько шагов:
    // даём ему время и перерисовываем, пока заголовок не обновится.
    for (var i = 0; i < 20 && find.text('Семья').evaluate().isEmpty; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }

    expect(tester.takeException(), isNull);
    expect(find.text('Семья'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(result?.listTitle, 'Семья');
  });
}
