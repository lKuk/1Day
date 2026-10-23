import 'package:flutter/material.dart' show ThemeMode;

import '../utils/dates.dart';

/// Настройки приложения (хранятся в settings.json, читаются и фоновой задачей).
class AppSettings {
  /// Время, в которое приходят уведомления.
  final int notifyHour;
  final int notifyMinute;

  /// Тема оформления: как в системе, светлая или тёмная.
  final ThemeMode themeMode;

  /// Для новой записи: включать ли напоминание заранее и за сколько дней.
  /// Число хранится и при выключенном флаге, чтобы не терялось.
  final bool defaultAdvance;
  final int defaultDaysBefore;

  /// Показывать поле «Комментарий» и добавлять комментарий в уведомления.
  final bool useComments;

  const AppSettings({
    this.notifyHour = kDefaultNotifyHour,
    this.notifyMinute = 0,
    this.themeMode = ThemeMode.system,
    this.defaultAdvance = true,
    this.defaultDaysBefore = 3,
    this.useComments = true,
  });

  String get notifyTimeLabel => formatTime(notifyHour, notifyMinute);

  AppSettings copyWith({
    int? notifyHour,
    int? notifyMinute,
    ThemeMode? themeMode,
    bool? defaultAdvance,
    int? defaultDaysBefore,
    bool? useComments,
  }) =>
      AppSettings(
        notifyHour: notifyHour ?? this.notifyHour,
        notifyMinute: notifyMinute ?? this.notifyMinute,
        themeMode: themeMode ?? this.themeMode,
        defaultAdvance: defaultAdvance ?? this.defaultAdvance,
        defaultDaysBefore: defaultDaysBefore ?? this.defaultDaysBefore,
        useComments: useComments ?? this.useComments,
      );

  Map<String, dynamic> toJson() => {
        'notifyHour': notifyHour,
        'notifyMinute': notifyMinute,
        'themeMode': themeMode.name,
        'defaultAdvance': defaultAdvance,
        'defaultDaysBefore': defaultDaysBefore,
        'useComments': useComments,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        notifyHour: ((j['notifyHour'] as num?)?.toInt() ?? kDefaultNotifyHour)
            .clamp(0, 23),
        notifyMinute: ((j['notifyMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        themeMode: ThemeMode.values.firstWhere((m) => m.name == j['themeMode'],
            orElse: () => ThemeMode.system),
        defaultAdvance: j['defaultAdvance'] as bool? ?? true,
        defaultDaysBefore:
            ((j['defaultDaysBefore'] as num?)?.toInt() ?? 3).clamp(1, 90),
        useComments: j['useComments'] as bool? ?? true,
      );
}
