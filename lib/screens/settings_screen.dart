import 'dart:io';

import 'package:flutter/material.dart';

import '../models/settings.dart';
import '../services/notification_service.dart';
import '../services/ringtone_service.dart';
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

  Future<void> _setSound(bool on) async {
    await _update(_settings.copyWith(soundEnabled: on));
    // iOS спрашивает разрешение на звук отдельно.
    if (on) await NotificationService.requestPermission();
  }

  Future<void> _pickRingtone() async {
    final picked = await RingtoneService.pick(_settings.soundUri);
    if (picked == null) return;
    await _update(
        _settings.copyWith(soundUri: picked.uri, soundTitle: picked.title));
  }

  Future<void> _editTitle() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TitleDialog(_settings.listTitle),
    );
    if (result == null) return;
    final t = result.trim();
    await _update(_settings.copyWith(
        listTitle: t.isEmpty ? AppSettings.defaultListTitle : t));
  }

  Future<void> _setDays(int days) =>
      _update(_settings.copyWith(defaultDaysBefore: days));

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
            const _SectionHeader('Оформление'),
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
            ListTile(
              leading: const Icon(Icons.title),
              title: const Text('Заголовок списка'),
              subtitle: Text(_settings.listTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: _editTitle,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.view_headline),
              title: const Text('Компактный список'),
              subtitle: const Text('В карточке только имя и дата рождения'),
              value: _settings.compactList,
              onChanged: (v) => _update(_settings.copyWith(compactList: v)),
            ),
            const _SectionHeader('Уведомления'),
            SwitchListTile(
              secondary: Icon(_settings.soundEnabled
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined),
              title: const Text('Звук уведомлений'),
              subtitle: Text(_settings.soundEnabled
                  ? 'Уведомления приходят со звуком'
                  : 'Уведомления приходят беззвучно'),
              value: _settings.soundEnabled,
              onChanged: _setSound,
            ),
            if (_settings.soundEnabled && RingtoneService.supported)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 72, right: 24),
                title: const Text('Мелодия'),
                subtitle: Text(_settings.soundTitle ?? 'По умолчанию'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickRingtone,
              ),
            // На iOS вибрацией управляет система вместе со звуком.
            if (Platform.isAndroid)
              SwitchListTile(
                secondary: const Icon(Icons.vibration),
                title: const Text('Вибрация'),
                subtitle: Text(_settings.vibrate
                    ? 'Телефон вибрирует при уведомлении'
                    : 'Без вибрации'),
                value: _settings.vibrate,
                onChanged: (v) => _update(_settings.copyWith(vibrate: v)),
              ),
            SwitchListTile(
              secondary: const Icon(Icons.card_giftcard),
              title: const Text('Напоминания заранее'),
              subtitle: const Text(
                  'Предупреждать за несколько дней, чтобы успеть с подарком'),
              value: _settings.useAdvance,
              onChanged: (v) => _update(_settings.copyWith(useAdvance: v)),
            ),
            if (_settings.useAdvance)
              SwitchListTile(
                contentPadding: const EdgeInsets.only(left: 72, right: 24),
                title: const Text('Включать для новых записей'),
                value: _settings.defaultAdvance,
                onChanged: (v) =>
                    _update(_settings.copyWith(defaultAdvance: v)),
              ),
            if (_settings.useAdvance && _settings.defaultAdvance)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 72, right: 8),
                title: const Text('За сколько дней'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Меньше',
                      icon: const Icon(Icons.remove),
                      onPressed: _settings.defaultDaysBefore > 1
                          ? () => _setDays(_settings.defaultDaysBefore - 1)
                          : null,
                    ),
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${_settings.defaultDaysBefore} дн.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Больше',
                      icon: const Icon(Icons.add),
                      onPressed: _settings.defaultDaysBefore < 90
                          ? () => _setDays(_settings.defaultDaysBefore + 1)
                          : null,
                    ),
                  ],
                ),
              ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Время уведомлений'),
              subtitle: Text(_settings.useAdvance
                  ? 'Во сколько приходят поздравления и напоминания заранее'
                  : 'Во сколько приходят поздравления'),
              trailing: Text(_settings.notifyTimeLabel,
                  style: Theme.of(context).textTheme.titleMedium),
              onTap: _pickTime,
            ),
            const _SectionHeader('Поля записи'),
            SwitchListTile(
              secondary: const Icon(Icons.lightbulb_outline),
              title: const Text('Идеи подарков'),
              subtitle: const Text(
                  'Список идей в записи и подсказка с идеями в напоминании'),
              value: _settings.useGifts,
              onChanged: (v) => _update(_settings.copyWith(useGifts: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.notes),
              title: const Text('Комментарии'),
              subtitle: const Text(
                  'Поле «Комментарий» в записи и текст комментария в уведомлениях'),
              value: _settings.useComments,
              onChanged: (v) => _update(_settings.copyWith(useComments: v)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Заголовок группы настроек — мелко, цветом темы, как в настройках Android.
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(title,
          style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
    );
  }
}

/// Окно «Заголовок списка». Контроллер живёт вместе с окном: если удалить
/// его сразу после pop, поле ещё рисуется во время анимации закрытия
/// и падает с «TextEditingController was used after being disposed».
class _TitleDialog extends StatefulWidget {
  final String initial;
  const _TitleDialog(this.initial);

  @override
  State<_TitleDialog> createState() => _TitleDialogState();
}

class _TitleDialogState extends State<_TitleDialog> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Заголовок списка'),
      content: TextField(
        controller: _c,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: AppSettings.defaultListTitle,
          border: OutlineInputBorder(),
        ),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
            onPressed: () =>
                Navigator.pop(context, AppSettings.defaultListTitle),
            child: const Text('По умолчанию')),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена')),
        FilledButton(
            onPressed: () => Navigator.pop(context, _c.text),
            child: const Text('Сохранить')),
      ],
    );
  }
}
