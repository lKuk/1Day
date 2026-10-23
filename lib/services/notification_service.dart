import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../utils/dates.dart';
import 'birthday_events.dart';
import 'storage.dart';
import 'widget_service.dart';

/// Планирование уведомлений и «догоняющий» показ пропущенных.
///
/// Схема надёжности:
/// 1. Ближайшие события планируются системой на время из настроек
///    (AlarmManager / iOS).
/// 2. [sync] вызывается при каждом запуске/возврате в приложение и (на Android)
///    фоновой задачей каждые ~15 минут, в том числе после перезагрузки.
///    Если время события прошло, а уведомление так и не было показано
///    (телефон был выключен, будильник не сработал и т.п.) — оно показывается
///    немедленно.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  // Настройки канала Android нельзя изменить после создания —
  // при изменении звука/важности нужно менять id.
  static const _channelId = 'bday_silent_v1';
  static const _channelName = 'Дни рождения';
  static const _channelDesc = 'Беззвучные напоминания о днях рождения';

  /// Лимит iOS — 64 запланированных уведомления, оставляем запас.
  static const _maxScheduled = 60;
  static const _testId = 2147480000;

  static Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings);
    await _android?.createNotificationChannel(const AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.high, // всплывающее (heads-up) уведомление
      playSound: false,
      enableVibration: false,
    ));
    _initialized = true;
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  /// Запрашивает разрешение на уведомления (без звука).
  static Future<void> requestPermission() async {
    await init();
    if (Platform.isAndroid) {
      await _android?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      await _ios?.requestPermissions(alert: true, badge: false, sound: false);
    }
  }

  /// Открывает системный экран разрешения точных будильников (Android 12+).
  static Future<void> requestExactAlarms() async {
    await _android?.requestExactAlarmsPermission();
  }

  static Future<bool> notificationsEnabled() async {
    if (!Platform.isAndroid) return true;
    return await _android?.areNotificationsEnabled() ?? true;
  }

  static Future<bool> exactAlarmsAllowed() async {
    if (!Platform.isAndroid) return true;
    return await _android?.canScheduleExactNotifications() ?? true;
  }

  static NotificationDetails _details(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          playSound: false,
          enableVibration: false,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.public,
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: false,
          presentBadge: false,
        ),
      );

  static Future<void> showTest() async {
    await init();
    const body = 'Так будет выглядеть напоминание: без звука, всплывающим окном.';
    await _plugin.show(_testId, '🎉 Проверка уведомлений', body, _details(body));
  }

  /// Главная процедура: показать пропущенные и перепланировать будущие.
  static Future<void> sync({DateTime? at}) async {
    await init();
    final now = at ?? DateTime.now();

    final people = await Storage.loadPeople();
    // Виджет обновляем при каждой синхронизации (запуск, изменения, фон).
    try {
      await WidgetService.update(people);
    } catch (_) {}
    final state = await Storage.loadState();
    final shown = Map<String, int>.from(
        (state['shown'] as Map?)?.map((k, v) => MapEntry('$k', (v as num).toInt())) ?? {});
    final scheduled =
        Set<String>.from((state['scheduled'] as List?)?.cast<String>() ?? []);
    final pending =
        (await _plugin.pendingNotificationRequests()).map((r) => r.id).toSet();

    final settings = await Storage.loadSettings();
    final events = buildEvents(people, now, settings);
    final today = dateOnly(now);
    final justShown = <int>{};

    // 1. События, время которых уже наступило.
    for (final e in events) {
      if (e.fireAt.isAfter(now) || shown.containsKey(e.key)) continue;

      final wasScheduled = scheduled.contains(e.key);
      if (wasScheduled && !pending.contains(e.id)) {
        // Система уже показала его вовремя.
        shown[e.key] = now.millisecondsSinceEpoch;
        continue;
      }
      if (!wasScheduled && e.birthday.isBefore(today)) {
        // Запись добавлена уже после даты — не «пропущено», не беспокоим.
        shown[e.key] = now.millisecondsSinceEpoch;
        continue;
      }
      // Пропущено (или только что добавлено) — показываем сейчас.
      if (pending.contains(e.id)) await _plugin.cancel(e.id);
      final t = e.texts(now);
      await _plugin.show(e.id, t.title, t.body, _details(t.body), payload: e.key);
      shown[e.key] = now.millisecondsSinceEpoch;
      justShown.add(e.id);
    }

    // 2. Будущие события.
    final future =
        events.where((e) => e.fireAt.isAfter(now)).take(_maxScheduled).toList();
    final futureIds = future.map((e) => e.id).toSet();
    final shownIds = shown.keys.map(notificationIdFor).toSet();

    // Снимаем устаревшие (удалённые люди, изменённые даты). Уже показанные
    // id не трогаем, иначе cancel() уберёт их из шторки.
    for (final id in pending.difference(futureIds).difference(shownIds)) {
      if (!justShown.contains(id) && id != _testId) await _plugin.cancel(id);
    }

    final signature = notificationIdFor(
        jsonEncode(people.map((p) => p.toJson()).toList()) +
            future
                .map((e) => '${e.key}@${e.fireAt}:${e.texts(e.fireAt).body}')
                .join(',') +
            '${await exactAlarmsAllowed()}');
    final upToDate = state['signature'] == signature &&
        futureIds.every(pending.contains);

    if (!upToDate) {
      final mode = await exactAlarmsAllowed()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      for (final e in future) {
        final t = e.texts(e.fireAt);
        try {
          await _plugin.zonedSchedule(
            e.id,
            t.title,
            t.body,
            // Абсолютный момент в UTC: локальное время (с учётом летнего
            // времени) уже посчитано DateTime. При смене часового пояса
            // всё перепланируется при следующей синхронизации.
            tz.TZDateTime.from(e.fireAt.toUtc(), tz.UTC),
            _details(t.body),
            androidScheduleMode: mode,
            payload: e.key,
          );
        } catch (_) {}
      }
    }

    // 3. Чистим старые отметки.
    final cutoff =
        now.subtract(const Duration(days: 800)).millisecondsSinceEpoch;
    shown.removeWhere((_, ts) => ts < cutoff);

    await Storage.saveState({
      'shown': shown,
      'scheduled': future.map((e) => e.key).toList(),
      'signature': signature,
      'lastSync': now.toIso8601String(),
    });
  }
}
