import '../utils/dates.dart';

/// Настройки приложения (хранятся в settings.json, читаются и фоновой задачей).
class AppSettings {
  /// Время, в которое приходят уведомления.
  final int notifyHour;
  final int notifyMinute;

  /// Показывать знак зодиака на экране редактирования.
  final bool showZodiac;

  const AppSettings({
    this.notifyHour = kDefaultNotifyHour,
    this.notifyMinute = 0,
    this.showZodiac = true,
  });

  String get notifyTimeLabel => formatTime(notifyHour, notifyMinute);

  AppSettings copyWith(
          {int? notifyHour, int? notifyMinute, bool? showZodiac}) =>
      AppSettings(
        notifyHour: notifyHour ?? this.notifyHour,
        notifyMinute: notifyMinute ?? this.notifyMinute,
        showZodiac: showZodiac ?? this.showZodiac,
      );

  Map<String, dynamic> toJson() => {
        'notifyHour': notifyHour,
        'notifyMinute': notifyMinute,
        'showZodiac': showZodiac,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        notifyHour: ((j['notifyHour'] as num?)?.toInt() ?? kDefaultNotifyHour)
            .clamp(0, 23),
        notifyMinute: ((j['notifyMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        showZodiac: j['showZodiac'] as bool? ?? true,
      );
}
