import 'package:flutter/material.dart';

import '../models/person.dart';

/// Цвета записей, которые не зависят от пола (годовщина, праздник, событие).
const kindSeedColors = {
  EntryKind.anniversary: Color(0xFF8E5BD9),
  EntryKind.holiday: Color(0xFF2EA35A),
  EntryKind.event: Color(0xFFF08A24),
};

ColorScheme _whiten(ColorScheme cs, Brightness b) {
  if (b != Brightness.light) return cs;
  // Фоны (экраны, шапка, карточки, диалоги, календарь) — чисто белые
  // вместо оттенков, которые даёт fromSeed.
  return cs.copyWith(
    surface: Colors.white,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Colors.white,
    surfaceContainerHigh: Colors.white,
  );
}

ColorScheme _scheme(Gender? gender, Brightness b) {
  final cs = switch (gender) {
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
  return _whiten(cs, b);
}

/// Выбранная в настройках тема; MaterialApp перестраивается при изменении.
final themeModeNotifier = ValueNotifier(ThemeMode.system);

/// Общая тема приложения — синяя.
ThemeData appTheme(Brightness b) =>
    ThemeData(colorScheme: _scheme(Gender.male, b), useMaterial3: true);

/// Тема записи: синеватая (М), розово-красная (Ж) или серая (не указан).
ThemeData genderTheme(Gender? gender, Brightness b) =>
    ThemeData(colorScheme: _scheme(gender, b), useMaterial3: true);

/// Тема записи с учётом типа: день рождения — по полу, остальные — свой цвет.
ThemeData entryTheme(EntryKind kind, Gender? gender, Brightness b) {
  final seed = kindSeedColors[kind];
  if (seed == null) return genderTheme(gender, b);
  return ThemeData(
      colorScheme:
          _whiten(ColorScheme.fromSeed(seedColor: seed, brightness: b), b),
      useMaterial3: true);
}

/// Цветная ли запись: у дня рождения без пола подложки нет.
bool isTinted(EntryKind kind, Gender? gender) =>
    kind != EntryKind.birthday || gender != null;

/// Значок типа записи.
IconData kindIcon(EntryKind kind) => switch (kind) {
      EntryKind.birthday => Icons.cake_outlined,
      EntryKind.anniversary => Icons.favorite_border,
      EntryKind.holiday => Icons.celebration_outlined,
      EntryKind.event => Icons.event_outlined,
    };
