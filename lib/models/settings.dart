import '../utils/dates.dart';

/// Настройки приложения (хранятся в settings.json, читаются и фоновой задачей).
class AppSettings {
  /// Время, в которое приходят уведомления.
  final int notifyHour;
  final int notifyMinute;

  const AppSettings({
    this.notifyHour = kDefaultNotifyHour,
    this.notifyMinute = 0,
  });

  String get notifyTimeLabel => formatTime(notifyHour, notifyMinute);

  AppSettings copyWith({int? notifyHour, int? notifyMinute}) => AppSettings(
        notifyHour: notifyHour ?? this.notifyHour,
        notifyMinute: notifyMinute ?? this.notifyMinute,
      );

  Map<String, dynamic> toJson() => {
        'notifyHour': notifyHour,
        'notifyMinute': notifyMinute,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        notifyHour: ((j['notifyHour'] as num?)?.toInt() ?? kDefaultNotifyHour)
            .clamp(0, 23),
        notifyMinute: ((j['notifyMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      );
}
