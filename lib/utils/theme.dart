import 'package:flutter/material.dart';

import '../models/person.dart';

ColorScheme _scheme(Gender? gender, Brightness b) {
  var cs = switch (gender) {
    Gender.male =>
      ColorScheme.fromSeed(seedColor: Colors.blueAccent, brightness: b),
    Gender.female =>
      ColorScheme.fromSeed(seedColor: const Color(0xFFE5486A), brightness: b),
    // Пол не указан — нейтральная серая гамма.
    null => ColorScheme.fromSeed(
        seedColor: Colors.grey,
        brightness: b,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ),
  };
  if (b == Brightness.light) {
    // Фоны (экраны, шапка, карточки, диалоги, календарь) — чисто белые
    // вместо оттенков, которые даёт fromSeed.
    cs = cs.copyWith(
      surface: Colors.white,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
    );
  }
  return cs;
}

/// Выбранная в настройках тема; MaterialApp перестраивается при изменении.
final themeModeNotifier = ValueNotifier(ThemeMode.system);

/// Общая тема приложения — синяя.
ThemeData appTheme(Brightness b) =>
    ThemeData(colorScheme: _scheme(Gender.male, b), useMaterial3: true);

/// Тема записи: синеватая (М), розово-красная (Ж) или серая (не указан).
ThemeData genderTheme(Gender? gender, Brightness b) =>
    ThemeData(colorScheme: _scheme(gender, b), useMaterial3: true);
