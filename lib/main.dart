import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_screen.dart';
import 'services/background.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.init();
    await initBackground();
  } catch (e) {
    debugPrint('Init error: $e');
  }
  runApp(const BirthdayApp());
}

class BirthdayApp extends StatelessWidget {
  const BirthdayApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) {
      // Монохромная тема: акценты чёрно-серые, без розового.
      var cs = ColorScheme.fromSeed(
        seedColor: Colors.grey,
        brightness: b,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      );
      if (b == Brightness.light) {
        // Фоны (экраны, шапка, карточки, диалоги, календарь) — чисто белые
        // вместо розоватых оттенков, которые даёт fromSeed.
        cs = cs.copyWith(
          surface: Colors.white,
          surfaceTint: Colors.transparent,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Colors.white,
          surfaceContainer: Colors.white,
          surfaceContainerHigh: Colors.white,
        );
      }
      return ThemeData(colorScheme: cs, useMaterial3: true);
    }
    return MaterialApp(
      title: 'Дни рождения',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeScreen(),
    );
  }
}
