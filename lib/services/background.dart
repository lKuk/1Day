import 'dart:io';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'notification_service.dart';

const _taskName = 'bdaySync';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    try {
      await NotificationService.sync();
    } catch (_) {}
    return true;
  });
}

/// Периодическая фоновая проверка (Android). WorkManager сам восстанавливает
/// задачи после перезагрузки и запускает просроченные сразу после включения
/// телефона — так пропущенные уведомления показываются даже без открытия
/// приложения.
Future<void> initBackground() async {
  if (!Platform.isAndroid) return;
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    'bday-sync-periodic',
    _taskName,
    frequency: const Duration(minutes: 15),
  );
}
