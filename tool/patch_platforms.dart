// Вносит в сгенерированные `flutter create` платформенные файлы настройки,
// нужные для уведомлений. Запуск из корня проекта:
//   dart run tool/patch_platforms.dart
// Скрипт идемпотентен — повторный запуск ничего не сломает.
import 'dart:io';

const _marker = 'bday-reminder-patch';

void main() {
  _patchManifest();
  _patchGradle();
  _patchAppDelegate();
  stdout.writeln('Готово.');
}

void _patchManifest() {
  final f = File('android/app/src/main/AndroidManifest.xml');
  if (!f.existsSync()) {
    stderr.writeln('Не найден ${f.path}. Сначала выполните: flutter create .');
    exit(1);
  }
  var s = f.readAsStringSync();
  if (s.contains(_marker)) {
    stdout.writeln('AndroidManifest.xml: уже настроен');
    return;
  }
  const perms = '''
    <!-- $_marker -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>

''';
  const receivers = '''
        <!-- $_marker -->
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver" />
''';
  final appIdx = s.indexOf('<application');
  if (appIdx < 0 || !s.contains('</application>')) {
    stderr.writeln('AndroidManifest.xml: неожиданный формат, внесите правки вручную (см. README)');
    exit(1);
  }
  s = s.replaceRange(appIdx, appIdx, perms.trimLeft());
  s = s.replaceFirst('</application>', '$receivers    </application>');
  f.writeAsStringSync(s);
  stdout.writeln('AndroidManifest.xml: разрешения и ресиверы добавлены');
}

void _patchGradle() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  final isKts = kts.existsSync();
  final f = isKts ? kts : groovy;
  if (!f.existsSync()) {
    stderr.writeln('Не найден android/app/build.gradle(.kts)');
    exit(1);
  }
  var s = f.readAsStringSync();
  if (s.contains('desugar_jdk_libs')) {
    stdout.writeln('${f.path}: уже настроен');
    return;
  }
  final re = RegExp(r'compileOptions\s*\{');
  if (!re.hasMatch(s)) {
    stderr.writeln('${f.path}: не найден блок compileOptions, см. README');
    exit(1);
  }
  final flag = isKts
      ? 'isCoreLibraryDesugaringEnabled = true'
      : 'coreLibraryDesugaringEnabled true';
  s = s.replaceFirst(re, 'compileOptions {\n        $flag');
  s += isKts
      ? '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
      : "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n";
  f.writeAsStringSync(s);
  stdout.writeln('${f.path}: включён core library desugaring');
}

void _patchAppDelegate() {
  final f = File('ios/Runner/AppDelegate.swift');
  if (!f.existsSync()) {
    stdout.writeln('iOS-проект не найден — пропускаю');
    return;
  }
  var s = f.readAsStringSync();
  if (s.contains('UNUserNotificationCenter.current().delegate')) {
    stdout.writeln('AppDelegate.swift: уже настроен');
    return;
  }
  if (!s.contains('import UserNotifications')) {
    s = s.replaceFirst('import UIKit', 'import UIKit\nimport UserNotifications');
  }
  final idx = s.indexOf('return super.application(');
  if (idx < 0) {
    stderr.writeln('AppDelegate.swift: внесите правку вручную (см. README)');
    return;
  }
  final lineStart = s.lastIndexOf('\n', idx) + 1;
  final indent = s.substring(lineStart, idx);
  s = s.replaceRange(lineStart, lineStart,
      '${indent}UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate\n');
  f.writeAsStringSync(s);
  stdout.writeln('AppDelegate.swift: делегат уведомлений установлен');
}
