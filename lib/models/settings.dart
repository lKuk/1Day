import 'package:flutter/material.dart' show ThemeMode;

import '../utils/dates.dart';

/// Настройки приложения (хранятся в settings.json, читаются и фоновой задачей).
class AppSettings {
  static const defaultListTitle = '1День';

  /// Прежний заголовок по умолчанию: у тех, кто его не менял, он хранится
  /// в settings.json — заменяем на новое название.
  static const _legacyListTitle = 'Дни рождения';

  /// Заголовок главного экрана.
  final String listTitle;

  /// Время, в которое приходят уведомления.
  final int notifyHour;
  final int notifyMinute;

  /// Тема оформления: как в системе, светлая или тёмная.
  final ThemeMode themeMode;

  /// Функция «напоминания заранее» целиком. Выключена — предварительные
  /// уведомления не приходят, а настройки записей сохраняются как были.
  final bool useAdvance;

  /// Для новой записи: включать ли напоминание заранее и за сколько дней.
  /// Число хранится и при выключенном флаге, чтобы не терялось.
  final bool defaultAdvance;
  final int defaultDaysBefore;

  /// Показывать поле «Комментарий» и добавлять комментарий в уведомления.
  final bool useComments;

  /// Список идей подарков в записи и подсказка с идеями в напоминании.
  final bool useGifts;

  /// Звук уведомлений. [soundUri] — выбранная мелодия Android
  /// (null — стандартный звук уведомлений), [soundTitle] — её название.
  final bool soundEnabled;

  /// Компактный список: в карточке только название и дата.
  final bool compactList;
  final String? soundUri;
  final String? soundTitle;

  /// Вибрация при уведомлении (Android).
  final bool vibrate;

  const AppSettings({
    this.listTitle = defaultListTitle,
    this.notifyHour = kDefaultNotifyHour,
    this.notifyMinute = 0,
    this.themeMode = ThemeMode.system,
    this.useAdvance = true,
    this.defaultAdvance = true,
    this.defaultDaysBefore = 3,
    this.useComments = true,
    this.useGifts = true,
    this.soundEnabled = false,
    this.compactList = false,
    this.soundUri,
    this.soundTitle,
    this.vibrate = false,
  });

  String get notifyTimeLabel => formatTime(notifyHour, notifyMinute);

  AppSettings copyWith({
    String? listTitle,
    int? notifyHour,
    int? notifyMinute,
    ThemeMode? themeMode,
    bool? useAdvance,
    bool? defaultAdvance,
    int? defaultDaysBefore,
    bool? useComments,
    bool? useGifts,
    bool? soundEnabled,
    bool? compactList,
    String? soundUri,
    String? soundTitle,
    bool? vibrate,
  }) =>
      AppSettings(
        listTitle: listTitle ?? this.listTitle,
        notifyHour: notifyHour ?? this.notifyHour,
        notifyMinute: notifyMinute ?? this.notifyMinute,
        themeMode: themeMode ?? this.themeMode,
        useAdvance: useAdvance ?? this.useAdvance,
        defaultAdvance: defaultAdvance ?? this.defaultAdvance,
        defaultDaysBefore: defaultDaysBefore ?? this.defaultDaysBefore,
        useComments: useComments ?? this.useComments,
        useGifts: useGifts ?? this.useGifts,
        soundEnabled: soundEnabled ?? this.soundEnabled,
        compactList: compactList ?? this.compactList,
        soundUri: soundUri ?? this.soundUri,
        soundTitle: soundTitle ?? this.soundTitle,
        vibrate: vibrate ?? this.vibrate,
      );

  Map<String, dynamic> toJson() => {
        'listTitle': listTitle,
        'notifyHour': notifyHour,
        'notifyMinute': notifyMinute,
        'themeMode': themeMode.name,
        'useAdvance': useAdvance,
        'defaultAdvance': defaultAdvance,
        'defaultDaysBefore': defaultDaysBefore,
        'useComments': useComments,
        'useGifts': useGifts,
        'soundEnabled': soundEnabled,
        'compactList': compactList,
        if (soundUri != null) 'soundUri': soundUri,
        if (soundTitle != null) 'soundTitle': soundTitle,
        'vibrate': vibrate,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        listTitle: switch ((j['listTitle'] as String?)?.trim()) {
          final t? when t.isNotEmpty && t != _legacyListTitle => t,
          _ => defaultListTitle,
        },
        notifyHour: ((j['notifyHour'] as num?)?.toInt() ?? kDefaultNotifyHour)
            .clamp(0, 23),
        notifyMinute: ((j['notifyMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        themeMode: ThemeMode.values.firstWhere((m) => m.name == j['themeMode'],
            orElse: () => ThemeMode.system),
        useAdvance: j['useAdvance'] as bool? ?? true,
        defaultAdvance: j['defaultAdvance'] as bool? ?? true,
        defaultDaysBefore:
            ((j['defaultDaysBefore'] as num?)?.toInt() ?? 3).clamp(1, 90),
        useComments: j['useComments'] as bool? ?? true,
        useGifts: j['useGifts'] as bool? ?? true,
        soundEnabled: j['soundEnabled'] as bool? ?? false,
        compactList: j['compactList'] as bool? ?? false,
        soundUri: j['soundUri'] as String?,
        soundTitle: j['soundTitle'] as String?,
        vibrate: j['vibrate'] as bool? ?? false,
      );
}
