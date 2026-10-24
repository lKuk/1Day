import 'dart:io';

import 'package:flutter/material.dart';

import '../models/person.dart';
import '../models/settings.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../services/storage.dart';
import '../utils/dates.dart';
import '../utils/theme.dart';
import 'about_screen.dart';
import 'edit_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _MenuAction { settings, export, import, test, about }

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<Person> _people = [];
  AppSettings _settings = const AppSettings();
  bool _loading = true;
  bool _notificationsOk = true;
  bool _exactOk = true;
  bool _searching = false;
  String _query = '';

  /// Фильтр по типу записи (null — все).
  EntryKind? _filter;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _start() async {
    await _reload();
    await NotificationService.requestPermission();
    await _refresh();
  }

  /// Перечитать данные, проверить разрешения и «догнать» пропущенные уведомления.
  Future<void> _refresh() async {
    await _reload();
    final n = await NotificationService.notificationsEnabled();
    final e = await NotificationService.exactAlarmsAllowed();
    if (mounted) {
      setState(() {
        _notificationsOk = n;
        _exactOk = e;
      });
    }
    await _sync();
  }

  Future<void> _reload() async {
    final people = await Storage.loadPeople();
    final settings = await Storage.loadSettings();
    if (!mounted) return;
    setState(() {
      _people = people;
      _settings = settings;
      _loading = false;
    });
  }

  Future<void> _sync() async {
    try {
      await NotificationService.sync();
    } catch (e) {
      _snack('Не удалось запланировать уведомления: $e');
    }
  }

  Future<void> _persist() async {
    await Storage.savePeople(_people);
    await _sync();
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openEditor(
      [Person? person, EntryKind kind = EntryKind.birthday]) async {
    final result = await Navigator.push<EditResult>(
      context,
      MaterialPageRoute(
          builder: (_) => EditPersonScreen(
              person: person, kind: kind, settings: _settings)),
    );
    if (result == null) return;
    setState(() {
      if (result.deleted) {
        _people.removeWhere((p) => p.id == person!.id);
      } else {
        final saved = result.saved!;
        final i = _people.indexWhere((p) => p.id == saved.id);
        if (i >= 0) {
          _people[i] = saved;
        } else {
          _people.add(saved);
        }
      }
    });
    await _persist();
  }

  /// «+»: сначала выбираем, что добавить.
  Future<void> _addNew() async {
    final kind = await showModalBottomSheet<EntryKind>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final k in EntryKind.values)
              ListTile(
                leading: Text(k.emoji, style: const TextStyle(fontSize: 24)),
                title: Text(k.label),
                subtitle: Text(switch (k) {
                  EntryKind.birthday => 'Возраст, юбилеи, идеи подарков',
                  EntryKind.anniversary =>
                    'Свадьба, знакомство, начало работы — сколько лет',
                  EntryKind.holiday => '8 Марта, День учителя, Новый год…',
                  EntryKind.event => 'Продлить страховку, пройти ТО, оплатить…',
                }),
                onTap: () => Navigator.pop(ctx, k),
              ),
          ],
        ),
      ),
    );
    if (kind != null) await _openEditor(null, kind);
  }

  Future<void> _export() async {
    if (_people.isEmpty) {
      _snack('Список пуст — нечего сохранять');
      return;
    }
    try {
      final path = await BackupService.export(_people);
      if (path != null) _snack('Резервная копия сохранена');
    } catch (e) {
      _snack('Ошибка экспорта: $e');
    }
  }

  Future<void> _import() async {
    List<Person>? imported;
    try {
      imported = await BackupService.pickAndParse();
    } on FormatException catch (e) {
      _snack('Ошибка импорта: ${e.message}');
      return;
    } catch (e) {
      _snack('Ошибка импорта: $e');
      return;
    }
    if (imported == null || !mounted) return;
    if (imported.isEmpty) {
      _snack('В файле нет записей');
      return;
    }

    final mode = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Импорт'),
        content: Text('В файле записей: ${imported!.length}.\n\n'
            '«Заменить» — текущий список будет удалён.\n'
            '«Объединить» — записи будут добавлены, совпадающие обновлены.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, 'merge'),
              child: const Text('Объединить')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, 'replace'),
              child: const Text('Заменить')),
        ],
      ),
    );
    if (mode == null) return;

    setState(() {
      if (mode == 'replace') {
        _people = List.of(imported!);
      } else {
        final byId = {for (final p in _people) p.id: p};
        for (final p in imported!) {
          byId[p.id] = p;
        }
        _people = byId.values.toList();
      }
    });
    await _persist();
    _snack('Импортировано: ${imported.length}');
  }

  void _openAbout() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const AboutScreen()));

  Future<void> _openSettings() async {
    final updated = await Navigator.push<AppSettings>(
      context,
      MaterialPageRoute(builder: (_) => SettingsScreen(settings: _settings)),
    );
    if (updated == null || !mounted) return;
    setState(() => _settings = updated);
    await _sync();
  }

  void _closeSearch() => setState(() {
        _searching = false;
        _query = '';
        _search.clear();
      });

  Future<void> _onMenu(_MenuAction a) async {
    switch (a) {
      case _MenuAction.settings:
        await _openSettings();
      case _MenuAction.export:
        await _export();
      case _MenuAction.import:
        await _import();
      case _MenuAction.test:
        await NotificationService.requestPermission();
        await NotificationService.showTest();
      case _MenuAction.about:
        _openAbout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sorted = List.of(_people)
      ..sort((a, b) {
        final c = a.daysUntil(now).compareTo(b.daysUntil(now));
        return c != 0 ? c : a.name.compareTo(b.name);
      });
    // Фильтр показываем, только если в списке больше одного типа.
    final kinds = {for (final p in _people) p.kind};
    final filter = kinds.length > 1 && kinds.contains(_filter) ? _filter : null;
    final visible = sorted
        .where((p) =>
            (filter == null || p.kind == filter) &&
            (_query.isEmpty || p.name.toLowerCase().contains(_query)))
        .toList();

    /// Заголовок раздела: месяц ближайшей даты (с годом, если не текущий).
    String monthOf(Person p) {
      final d = p.nextBirthday(now);
      final m = monthsNominative[d.month - 1];
      return d.year == now.year ? m : '$m ${d.year}';
    }

    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeSearch();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _searching
              ? IconButton(
                  tooltip: 'Закрыть поиск',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _closeSearch,
                )
              : null,
          title: _searching
              ? TextField(
                  controller: _search,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Поиск',
                    border: InputBorder.none,
                  ),
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                )
              : Text(_settings.listTitle),
          actions: [
            if (_searching && _query.isNotEmpty)
              IconButton(
                tooltip: 'Очистить',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() {
                  _query = '';
                  _search.clear();
                }),
              ),
            if (!_searching)
              IconButton(
                tooltip: 'Поиск',
                icon: const Icon(Icons.search),
                onPressed: () => setState(() => _searching = true),
              ),
            PopupMenuButton<_MenuAction>(
              onSelected: _onMenu,
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _MenuAction.settings,
                  child: ListTile(
                      leading: Icon(Icons.settings_outlined),
                      title: Text('Настройки')),
                ),
                PopupMenuItem(
                  value: _MenuAction.export,
                  child: ListTile(
                      leading: Icon(Icons.upload_file),
                      title: Text('Экспорт в файл')),
                ),
                PopupMenuItem(
                  value: _MenuAction.import,
                  child: ListTile(
                      leading: Icon(Icons.download),
                      title: Text('Импорт из файла')),
                ),
                PopupMenuItem(
                  value: _MenuAction.test,
                  child: ListTile(
                      leading: Icon(Icons.notifications_outlined),
                      title: Text('Тестовое уведомление')),
                ),
                PopupMenuItem(
                  value: _MenuAction.about,
                  child: ListTile(
                      leading: Icon(Icons.info_outline),
                      title: Text('О программе')),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: 'Добавить',
          onPressed: _addNew,
          child: const Icon(Icons.add),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    if (!_notificationsOk)
                      _WarningCard(
                        text: 'Уведомления отключены — напоминания не придут.',
                        action: 'Разрешить',
                        onPressed: () async {
                          await NotificationService.requestPermission();
                          await _refresh();
                        },
                      ),
                    if (Platform.isAndroid && !_exactOk)
                      _WarningCard(
                        text: 'Нет разрешения «Будильники и напоминания» — '
                            'уведомления могут прийти позже ${_settings.notifyTimeLabel}.',
                        action: 'Настроить',
                        onPressed: NotificationService.requestExactAlarms,
                      ),
                    if (kinds.length > 1)
                      _KindFilter(
                        kinds: [
                          for (final k in EntryKind.values)
                            if (kinds.contains(k)) k,
                        ],
                        selected: filter,
                        onSelected: (k) => setState(() => _filter = k),
                      ),
                    if (sorted.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 120),
                        child: Column(
                          children: [
                            Icon(Icons.event_note_outlined, size: 72),
                            SizedBox(height: 12),
                            Text(
                                'Пока ничего нет.\nНажмите «+», чтобы добавить '
                                'день рождения, годовщину, праздник или событие.',
                                textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    if (sorted.isNotEmpty && visible.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 120),
                        child: Text('Ничего не найдено',
                            textAlign: TextAlign.center),
                      ),
                    for (final (i, p) in visible.indexed) ...[
                      if (i == 0 || monthOf(visible[i - 1]) != monthOf(p))
                        _MonthHeader(monthOf(p)),
                      _PersonTile(
                          person: p,
                          now: now,
                          showAdvance: _settings.useAdvance,
                          compact: _settings.compactList,
                          onTap: () => _openEditor(p)),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  final String text;
  final String action;
  final VoidCallback onPressed;
  const _WarningCard(
      {required this.text, required this.action, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.errorContainer,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.warning_amber, color: cs.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
                child: Text(text,
                    style: TextStyle(color: cs.onErrorContainer))),
            TextButton(onPressed: onPressed, child: Text(action)),
          ],
        ),
      ),
    );
  }
}

/// Чипы «Все / Дни рождения / Праздники…» — только для типов, что есть в списке.
class _KindFilter extends StatelessWidget {
  final List<EntryKind> kinds;
  final EntryKind? selected;
  final ValueChanged<EntryKind?> onSelected;
  const _KindFilter(
      {required this.kinds, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, EntryKind? k) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(label),
            selected: selected == k,
            showCheckmark: false,
            onSelected: (_) => onSelected(k),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
      child: Row(
        children: [
          chip('Все', null),
          for (final k in kinds) chip('${k.emoji} ${k.pluralLabel}', k),
        ],
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final String label;
  const _MonthHeader(this.label);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(label,
          style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
    );
  }
}

class _PersonTile extends StatelessWidget {
  final Person person;
  final DateTime now;
  final VoidCallback onTap;

  /// Колокольчик «напоминание заранее» — только если функция включена.
  final bool showAdvance;

  /// Компактный вид: одна строка — название и дата.
  final bool compact;
  const _PersonTile(
      {required this.person,
      required this.now,
      required this.showAdvance,
      required this.compact,
      required this.onTap});

  /// У людей — инициалы, у остальных записей — значок типа.
  String get _initials {
    if (!person.kind.hasGender) return person.kind.emoji;
    final parts = person.name.split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
    return parts.take(2).map((s) => s[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final theme =
        entryTheme(person.kind, person.gender, Theme.of(context).brightness);
    final cs = theme.colorScheme;
    final days = person.daysUntil(now);
    final age = person.ageAt(now);
    final turning = person.turningAge(now);
    final isToday = days == 0;
    // День рождения без пола — обычная запись без подложки, как раньше.
    final tileColor = isTinted(person.kind, person.gender)
        ? cs.primaryContainer.withValues(alpha: 0.35)
        : null;
    final avatar = CircleAvatar(
      radius: compact ? 14 : 20,
      backgroundColor: isToday ? cs.primary : cs.primaryContainer,
      foregroundColor: isToday ? cs.onPrimary : cs.onPrimaryContainer,
      child: Text(_initials,
          style: compact ? const TextStyle(fontSize: 11) : null),
    );
    const bold = TextStyle(fontWeight: FontWeight.bold);

    if (compact) {
      return Theme(
        data: theme,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
          child: ListTile(
            onTap: onTap,
            dense: true,
            visualDensity: VisualDensity.compact,
            tileColor: tileColor,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            leading: avatar,
            title: Text(person.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: isToday ? bold : null),
            trailing: Text(
                isToday ? '🎉 ${person.dateLabel}' : person.dateLabel,
                style:
                    theme.textTheme.bodyMedium?.merge(isToday ? bold : null)),
          ),
        ),
      );
    }

    final isAnniversary = person.kind == EntryKind.anniversary;
    final line1 = age != null && !isAnniversary
        ? '${person.dateLabel} · $age ${yearsWord(age)}'
        : person.dateLabel;
    final jubilee = turning != null && isJubilee(turning) ? ' — юбилей 🎖' : '';
    // День рождения — «исполнится 30», годовщина — «будет 10 лет».
    final count = turning == null || turning <= 0
        ? null
        : isAnniversary
            ? '$turning ${yearsWord(turning)}'
            : '$turning';
    final turnText = count == null
        ? ''
        : isAnniversary
            ? ' · будет $count$jubilee'
            : ' · исполнится $count$jubilee';
    final todayText = count == null
        ? ''
        : isAnniversary
            ? ' $count$jubilee'
            : ' Исполняется $count$jubilee';
    final line2 = isToday
        ? '🎉 Сегодня!$todayText'
        : days == 1
            ? 'Завтра$turnText'
            : 'Через $days ${daysWord(days)}$turnText';

    return Theme(
      data: theme,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: ListTile(
          onTap: onTap,
          tileColor: tileColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: avatar,
          title: Text(person.name, style: isToday ? bold : null),
          subtitle: Text('$line1\n$line2'),
          isThreeLine: true,
          trailing: showAdvance
              ? Icon(
                  person.daysBefore > 0
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_none_outlined,
                  color: person.daysBefore > 0 ? cs.primary : cs.outline,
                )
              : null,
        ),
      ),
    );
  }
}
