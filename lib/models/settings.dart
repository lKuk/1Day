import 'package:flutter/material.dart' show ThemeMode;

import '../utils/dates.dart';

/// Настройки приложения (хранятся в settings.json, читаются и фоновой задачей).
class AppSettings {
  /// Время, в которое приходят уведомления.
  final int notifyHour;
  final int notifyMinute;

  /// Тема оформления: как в системе, светлая или тёмная.
  final ThemeMode themeMode;

  const AppSettings({
    this.notifyHour = kDefaultNotifyHour,
    this.notifyMinute = 0,
    this.themeMode = ThemeMode.system,
  });

  String get notifyTimeLabel => formatTime(notifyHour, notifyMinute);

  AppSettings copyWith(
          {int? notifyHour, int? notifyMinute, ThemeMode? themeMode}) =>
      AppSettings(
        notifyHour: notifyHour ?? this.notifyHour,
        notifyMinute: notifyMinute ?? this.notifyMinute,
        themeMode: themeMode ?? this.themeMode,
      );

  Map<String, dynamic> toJson() => {
        'notifyHour': notifyHour,
        'notifyMinute': notifyMinute,
        'themeMode': themeMode.name,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        notifyHour: ((j['notifyHour'] as num?)?.toInt() ?? kDefaultNotifyHour)
            .clamp(0, 23),
        notifyMinute: ((j['notifyMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        themeMode: ThemeMode.values.firstWhere(
            (m) => m.name == j['themeMode'],
            orElse: () => ThemeMode.system),
      );
}
