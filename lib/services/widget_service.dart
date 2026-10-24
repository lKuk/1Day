import 'dart:convert';
import 'dart:io';

import 'package:home_widget/home_widget.dart';

import '../models/person.dart';

/// Виджет на рабочем столе (Android). Передаём весь список, а ближайшие три
/// события виджет выбирает сам при каждой отрисовке
/// (android/.../BirthdayWidgetProvider.kt).
class WidgetService {
  static const _provider = 'com.example.bday_reminder.BirthdayWidgetProvider';

  static Future<void> update(List<Person> people) async {
    if (!Platform.isAndroid) return;
    final data = jsonEncode([
      for (final p in people)
        {
          'k': p.kind.code,
          'n': p.name,
          'd': p.day,
          'm': p.month,
          'y': p.year,
          'g': p.gender?.code,
        },
    ]);
    await HomeWidget.saveWidgetData<String>('people', data);
    await HomeWidget.updateWidget(qualifiedAndroidName: _provider);
  }
}
