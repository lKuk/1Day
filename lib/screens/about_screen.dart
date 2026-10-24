import 'package:flutter/material.dart';

/// Версия приложения — та же, что в pubspec.yaml.
const kAppVersion = '1.0.0';
const _author = 'lkaa';

/// Экран «О программе»: назначение, возможности и автор.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _features = <(IconData, String, String)>[
    (
      Icons.event_note,
      'Список по месяцам',
      'Ближайшие дни рождения сверху, разделы по месяцам, поиск по имени'
    ),
    (
      Icons.cake_outlined,
      'Возраст, юбилеи и знак зодиака',
      'Сколько исполнится и через сколько дней, круглые даты отмечены 🎖'
    ),
    (
      Icons.notifications_active_outlined,
      'Надёжные напоминания',
      'В выбранное время, заранее за N дней, кнопка «Напомнить через час». '
          'Пропущенное из-за выключенного телефона придёт позже'
    ),
    (
      Icons.volume_up_outlined,
      'Звук и вибрация',
      'Беззвучно или с выбранной мелодией, с вибрацией или без'
    ),
    (
      Icons.spellcheck,
      'Грамотные тексты',
      'Имена склоняются: «день рождения у Алексея», «Алексею исполнится 30 лет»'
    ),
    (
      Icons.card_giftcard,
      'Идеи подарков',
      'Список идей для каждого человека, подаренное отмечается галочкой'
    ),
    (
      Icons.male,
      'Цвет по полу',
      'Синие карточки для мужчин, розово-красные для женщин'
    ),
    (
      Icons.widgets_outlined,
      'Виджет на рабочий стол',
      'Три ближайших дня рождения прямо на экране телефона'
    ),
    (
      Icons.import_export,
      'Резервная копия',
      'Экспорт и импорт всего списка в файл'
    ),
    (
      Icons.tune,
      'Гибкие настройки',
      'Тема, компактный список, заголовок, отключаемые функции'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('О программе')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        children: [
          Center(
            child: CircleAvatar(
              radius: 36,
              backgroundColor: cs.primaryContainer,
              child: const Text('🎂', style: TextStyle(fontSize: 36)),
            ),
          ),
          const SizedBox(height: 12),
          Text('Дни рождения',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall),
          Text('Версия $kAppVersion',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 20),
          Text(
            'Приложение помнит дни рождения близких, друзей и коллег '
            'и вовремя напоминает о них, чтобы вы успели поздравить '
            'и подготовить подарок. Все данные хранятся только на вашем '
            'телефоне, без регистрации и интернета.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Text('Возможности',
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: cs.primary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          for (final (icon, title, text) in _features)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon, color: cs.primary),
              title: Text(title),
              subtitle: Text(text),
            ),
          const Divider(height: 32),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_outline),
            title: const Text('Автор'),
            subtitle: const Text(_author),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: const Text('Лицензии'),
            subtitle: const Text('Склонение имён — правила Petrovich (MIT) '
                'и другие открытые библиотеки'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Дни рождения',
              applicationVersion: kAppVersion,
              applicationLegalese: '© $_author',
            ),
          ),
        ],
      ),
    );
  }
}
