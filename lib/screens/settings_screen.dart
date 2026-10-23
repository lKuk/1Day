import 'package:flutter/material.dart';

import '../models/settings.dart';
import '../services/storage.dart';
import '../utils/theme.dart';

/// Экран настроек. Возвращает новые настройки, если они изменились.
class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  const SettingsScreen({super.key, required this.settings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettings _settings = widget.settings;

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          TimeOfDay(hour: _settings.notifyHour, minute: _settings.notifyMinute),
      helpText: 'Время уведомлений',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    await _update(_settings.copyWith(
        notifyHour: picked.hour, notifyMinute: picked.minute));
  }

  Future<void> _setTheme(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    await _update(_settings.copyWith(themeMode: mode));
  }

  Future<void> _update(AppSettings updated) async {
    await Storage.saveSettings(updated);
    if (mounted) setState(() => _settings = updated);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _settings);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Настройки')),
        body: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Время уведомлений'),
              subtitle: const Text(
                  'Во сколько приходят поздравления и напоминания заранее'),
              trailing: Text(_settings.notifyTimeLabel,
                  style: Theme.of(context).textTheme.titleMedium),
              onTap: _pickTime,
            ),
            const ListTile(
              leading: Icon(Icons.palette_outlined),
              title: Text('Тема'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('Системная'),
                      icon: Icon(Icons.brightness_auto_outlined)),
                  ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Светлая'),
                      icon: Icon(Icons.light_mode_outlined)),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Тёмная'),
                      icon: Icon(Icons.dark_mode_outlined)),
                ],
                selected: {_settings.themeMode},
                showSelectedIcon: false,
                onSelectionChanged: (s) => _setTheme(s.first),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
