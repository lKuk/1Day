import 'package:flutter/material.dart';

import '../models/person.dart';

ColorScheme _scheme(Gender? gender, Brightness b) {
  // Пол не указан — обычная синяя гамма приложения.
  var cs = ColorScheme.fromSeed(
    seedColor:
        gender == Gender.female ? const Color(0xFFE5486A) : Colors.blueAccent,
    brightness: b,
  );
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

/// Общая тема приложения — синяя.
ThemeData appTheme(Brightness b) =>
    ThemeData(colorScheme: _scheme(null, b), useMaterial3: true);

/// Тема записи: синеватая (М), розово-красная (Ж) или обычная (не указан).
ThemeData genderTheme(Gender? gender, Brightness b) =>
    ThemeData(colorScheme: _scheme(gender, b), useMaterial3: true);
