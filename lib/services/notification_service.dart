import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/settings.dart';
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
///
/// В каждом уведомлении есть кнопка «Напомнить через час» ([_snooze]).
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  // Настройки канала Android нельзя изменить после создания —
  // при изменении звука/важности нужно менять id.
  static const _channelId = 'bday_silent_v1';
  // Имя и описание канала менять можно: система обновит их у того же id.
  static const _channelName = '1День';
  static const _channelDesc =
      'Беззвучные напоминания о днях рождения, праздниках и событиях';
  static const _customChannelDesc =
      'Напоминания о днях рождения, праздниках и событиях';

  /// Каналы со звуком и/или вибрацией: свой id на каждое сочетание
  /// (мелодия + вибрация), прежние удаляются. `bday_sound_` — старый префикс.
  static const _customChannelPrefix = 'bday_ch_';
  static const _oldChannelPrefixes = ['bday_sound_', _customChannelPrefix];

  /// Лимит iOS — 64 запланированных уведомления, оставляем запас.
  static const _maxScheduled = 60;
  static const _testId = 2147480000;

  static const _snoozeAction = 'snooze';
  static const _snoozeLabel = 'Напомнить через час';
  static const _snoozeDelay = Duration(hours: 1);
  static const _iosCategory = 'birthday';
  static const _formatVersion = 2;

  static Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    final settings = InitializationSettings(
      android: const AndroidInitializationSettings('@drawable/ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: [
          DarwinNotificationCategory(_iosCategory, actions: [
            DarwinNotificationAction.plain(_snoozeAction, _snoozeLabel),
          ]),
        ],
      ),
    );
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: onNotificationResponse,
    );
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

  /// Запрашивает разрешение на уведомления (на iOS — со звуком, только если
  /// звук включён в настройках).
  static Future<void> requestPermission() async {
    await init();
    if (Platform.isAndroid) {
      await _android?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      final s = await Storage.loadSettings();
      await _ios?.requestPermissions(
          alert: true, badge: false, sound: s.soundEnabled);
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

  static bool _isCustom(AppSettings s) => s.soundEnabled || s.vibrate;

  static String _channelFor(AppSettings s) {
    if (!_isCustom(s)) return _channelId;
    final sound = s.soundEnabled ? s.soundUri ?? 'default' : 'none';
    return '$_customChannelPrefix${notificationIdFor('$sound|${s.vibrate}')}';
  }

  static String _channelNameFor(AppSettings s) =>
      switch ((s.soundEnabled, s.vibrate)) {
        (true, true) => '1День (звук и вибрация)',
        (true, false) => '1День (со звуком)',
        (false, true) => '1День (вибрация)',
        _ => _channelName,
      };

  static AndroidNotificationSound? _soundOf(AppSettings s) =>
      s.soundUri == null ? null : UriAndroidNotificationSound(s.soundUri!);

  /// Создаёт канал под текущие звук и вибрацию и удаляет прежние каналы.
  static Future<void> _ensureChannel(AppSettings s) async {
    final android = _android;
    if (android == null) return;
    final current = _channelFor(s);
    if (_isCustom(s)) {
      await android.createNotificationChannel(AndroidNotificationChannel(
        current,
        _channelNameFor(s),
        description: _customChannelDesc,
        importance: Importance.high,
        playSound: s.soundEnabled,
        sound: s.soundEnabled ? _soundOf(s) : null,
        enableVibration: s.vibrate,
      ));
    }
    for (final c in await android.getNotificationChannels() ?? const []) {
      if (_oldChannelPrefixes.any(c.id.startsWith) && c.id != current) {
        await android.deleteNotificationChannel(c.id);
      }
    }
  }

  static NotificationDetails _details(String body, AppSettings s) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelFor(s),
          _channelNameFor(s),
          channelDescription: _isCustom(s) ? _customChannelDesc : _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          playSound: s.soundEnabled,
          sound: s.soundEnabled ? _soundOf(s) : null,
          enableVibration: s.vibrate,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.public,
          styleInformation: BigTextStyleInformation(body),
          actions: const [
            AndroidNotificationAction(_snoozeAction, _snoozeLabel),
          ],
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: s.soundEnabled,
          presentBadge: false,
          categoryIdentifier: _iosCategory,
        ),
      );

  /// payload несёт текст, чтобы кнопка «через час» могла повторить
  /// уведомление (в том числе из фонового isolate, без загрузки данных).
  static String _payload(String key, String title, String body,
          {bool snoozed = false}) =>
      jsonEncode({'k': key, 't': title, 'b': body, if (snoozed) 's': true});

  static Map<String, dynamic>? _parsePayload(String? payload) {
    if (payload == null) return null;
    try {
      final data = jsonDecode(payload);
      return data is Map<String, dynamic> ? data : null;
    } catch (_) {
      return null; // старый формат — просто ключ события
    }
  }

  /// Нажатие на уведомление или его кнопку. Вызывается и в фоновом isolate,
  /// когда приложение закрыто.
  @pragma('vm:entry-point')
  static Future<void> onNotificationResponse(NotificationResponse r) async {
    if (r.actionId == _snoozeAction) await _snooze(r.payload);
  }

  static Future<void> _snooze(String? payload) async {
    final p = _parsePayload(payload);
    if (p == null) return;
    await init();
    final key = '${p['k']}';
    final title = '${p['t']}';
    final body = '${p['b']}';
    final settings = await Storage.loadSettings();
    await _ensureChannel(settings);
    final mode = await exactAlarmsAllowed()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    // Отдельный id: повторное «через час» заменяет предыдущее.
    await _plugin.zonedSchedule(
      notificationIdFor('snooze|$key'),
      title,
      body,
      tz.TZDateTime.now(tz.UTC).add(_snoozeDelay),
      _details(body, settings),
      androidScheduleMode: mode,
      payload: _payload(key, title, body, snoozed: true),
    );
  }

  static Future<void> showTest() async {
    await init();
    final settings = await Storage.loadSettings();
    await _ensureChannel(settings);
    const title = '🎉 Проверка уведомлений';
    final sound = (settings.soundEnabled ? 'со звуком' : 'без звука') +
        (settings.vibrate ? ' и с вибрацией' : '');
    final body = 'Так будет выглядеть напоминание: $sound, всплывающим окном.';
    await _plugin.show(_testId, title, body, _details(body, settings),
        payload: _payload('test', title, body));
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
    final shown = Map<String, int>.from((state['shown'] as Map?)
            ?.map((k, v) => MapEntry('$k', (v as num).toInt())) ??
        {});
    final scheduled =
        Set<String>.from((state['scheduled'] as List?)?.cast<String>() ?? []);
    final requests = await _plugin.pendingNotificationRequests();
    final pending = requests.map((r) => r.id).toSet();
    // Отложенные кнопкой «через час» не трогаем — их нет среди событий.
    final snoozed = {
      for (final r in requests)
        if (_parsePayload(r.payload)?['s'] == true) r.id,
    };

    final settings = await Storage.loadSettings();
    await _ensureChannel(settings);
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
      await _plugin.show(e.id, t.title, t.body, _details(t.body, settings),
          payload: _payload(e.key, t.title, t.body));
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
    for (final id in pending
        .difference(futureIds)
        .difference(shownIds)
        .difference(snoozed)) {
      if (!justShown.contains(id) && id != _testId) await _plugin.cancel(id);
    }

    // _formatVersion меняется вместе с видом уведомлений (кнопки, payload),
    // чтобы уже запланированные пересоздались.
    final signature = notificationIdFor('$_formatVersion|'
            '${jsonEncode(people.map((p) => p.toJson()).toList())}' +
        future
            .map((e) => '${e.key}@${e.fireAt}:${e.texts(e.fireAt).body}')
            .join(',') +
        '${await exactAlarmsAllowed()}|${_channelFor(settings)}');
    final upToDate =
        state['signature'] == signature && futureIds.every(pending.contains);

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
            _details(t.body, settings),
            androidScheduleMode: mode,
            payload: _payload(e.key, t.title, t.body),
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
