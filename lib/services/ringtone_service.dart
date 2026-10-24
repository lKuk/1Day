import 'dart:io';

import 'package:flutter/services.dart';

/// Системный выбор мелодии уведомлений (Android, MainActivity.kt).
/// На iOS системные мелодии приложению недоступны.
class RingtoneService {
  static const _channel = MethodChannel('bday/ringtone');

  static bool get supported => Platform.isAndroid;

  /// null — пользователь отменил выбор.
  static Future<({String uri, String title})?> pick(String? current) async {
    final r = await _channel
        .invokeMapMethod<String, String>('pick', {'current': current});
    if (r == null || r['uri'] == null) return null;
    return (uri: r['uri']!, title: r['title'] ?? 'Мелодия');
  }
}
