import 'package:flutter/material.dart';

/// Версия приложения — та же, что в pubspec.yaml.
const kAppVersion = '1.32.0';
const _author = 'lKAA';
const _authorFullName = 'Куклин Алексей';
const _copyrightYear = 2021;

/// Экран «О программе»: назначение, возможности и автор.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _features = <(IconData, String, String)>[
    (
      Icons.event_available,
      'Не только дни рождения',
      'Годовщины (свадьба, знакомство, начало работы), праздники и важные '
          'события — всё, что повторяется каждый год'
    ),
    (
      Icons.event_note,
      'Список по месяцам',
      'Ближайшие даты сверху, разделы по месяцам, фильтр по типу и поиск'
    ),
    (
      Icons.cake_outlined,
      'Возраст, юбилеи и знак зодиака',
      'Сколько исполнится или сколько лет годовщине, круглые даты отмечены 🎖'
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
      'Список идей к дню рождения, годовщине или празднику, '
          'подаренное отмечается галочкой'
    ),
    (
      Icons.male,
      'Цвет по полу',
      'Синие карточки для мужчин, розово-красные для женщин; '
          'у годовщин, праздников и событий — свой цвет'
    ),
    (
      Icons.widgets_outlined,
      'Виджет на рабочий стол',
      'Три ближайших события прямо на экране телефона'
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
              child: const Text('📅', style: TextStyle(fontSize: 36)),
            ),
          ),
          const SizedBox(height: 12),
          Text('1День',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall),
          Text('Версия $kAppVersion',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 20),
          Text(
            'Приложение помнит дни рождения близких, друзей и коллег, '
            'годовщины, праздники и другие важные даты, которые повторяются '
            'каждый год, и вовремя напоминает о них, чтобы вы успели '
            'поздравить, подготовить подарок или ничего не забыть. Все данные '
            'хранятся только на вашем телефоне, без регистрации и интернета.',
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
          const _AuthorTile(),
        ],
      ),
    );
  }
}

/// Строка «Автор». Секрет: 30 нажатий подряд показывают полное имя автора.
/// Пауза между нажатиями больше [_tapGap] начинает счёт заново.
class _AuthorTile extends StatefulWidget {
  const _AuthorTile();

  @override
  State<_AuthorTile> createState() => _AuthorTileState();
}

class _AuthorTileState extends State<_AuthorTile> {
  static const _tapsNeeded = 30;
  static const _tapGap = Duration(seconds: 2);

  int _taps = 0;
  DateTime? _lastTap;

  void _onTap() {
    final now = DateTime.now();
    final last = _lastTap;
    _taps = last != null && now.difference(last) <= _tapGap ? _taps + 1 : 1;
    _lastTap = now;
    if (_taps < _tapsNeeded) return;
    _taps = 0;
    // Закрывается только кнопкой OK: ни нажатие мимо окна (31-е нажатие
    // попадало туда), ни кнопка «назад» его не убирают.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: const Text('🎉', style: TextStyle(fontSize: 36)),
          // Обе строки одним обычным шрифтом, без крупного заголовка;
          // ниже мелко — копирайт и условия распространения.
          // Текст длинный — на маленьком экране прокручивается.
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Автор приложения:\n$_authorFullName',
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                Text(
                  '© $_copyrightYear lKAA',
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                // Условия распространения — по левому краю и чуть мельче.
                Text(
                  'Свобода творчества рождает лучшие решения!'
                  '\nДанное программное обеспечение распространяется на абсолютно бесплатных и открытых началах. Автор поощряет любое его использование, установку, копирование и свободное распространение среди доброжелателей. Передавайте его дальше, делитесь с единомышленниками, создавайте новое. Не забывайте поздравлять близких людей с Днем Рождения и годовщиной, помнить о праздниках и важных событиях в вашей жизни!',
                  textAlign: TextAlign.start,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.person_outline),
      title: const Text('Автор'),
      subtitle: const Text(_author),
      onTap: _onTap,
    );
  }
}
