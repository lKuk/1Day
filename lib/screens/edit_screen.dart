import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/person.dart';
import '../models/settings.dart';
import '../utils/dates.dart';
import '../utils/declension.dart';
import '../utils/theme.dart';
import 'gifts_screen.dart';

class EditResult {
  final Person? saved;
  final bool deleted;
  const EditResult.saved(Person p)
      : saved = p,
        deleted = false;
  const EditResult.deleted()
      : saved = null,
        deleted = true;
}

class EditPersonScreen extends StatefulWidget {
  final Person? person;

  /// Тип новой записи (у существующей берётся из неё).
  final EntryKind kind;

  final AppSettings settings;
  const EditPersonScreen(
      {super.key,
      this.person,
      this.kind = EntryKind.birthday,
      required this.settings});

  @override
  State<EditPersonScreen> createState() => _EditPersonScreenState();
}

class _EditPersonScreenState extends State<EditPersonScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _year;
  late final TextEditingController _comment;
  late List<Gift> _gifts;
  late final TextEditingController _daysBefore;
  late int _day;
  late int _month;
  late EntryKind _kind;
  late bool _advance;
  Gender? _gender;

  /// Склонение, исправленное вручную (null — автоматическое).
  String? _nameGen;
  String? _nameDat;

  bool get _isNew => widget.person == null;

  @override
  void initState() {
    super.initState();
    final p = widget.person;
    final now = DateTime.now();
    _name = TextEditingController(text: p?.name ?? '');
    _year = TextEditingController(text: p?.year?.toString() ?? '');
    _comment = TextEditingController(text: p?.comment ?? '');
    _gifts = List.of(p?.gifts ?? const <Gift>[]);
    // Новая запись — по настройкам, существующая — как сохранена.
    final s = widget.settings;
    final before =
        p?.daysBefore ?? (s.defaultAdvance ? s.defaultDaysBefore : 0);
    _daysBefore = TextEditingController(
        text: '${before > 0 ? before : s.defaultDaysBefore}');
    _day = p?.day ?? now.day;
    _month = p?.month ?? now.month;
    _kind = p?.kind ?? widget.kind;
    _advance = before > 0;
    _gender = p?.gender;
    _nameGen = p?.nameGenitive;
    _nameDat = p?.nameDative;
  }

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    _comment.dispose();
    _daysBefore.dispose();
    super.dispose();
  }

  /// Пол учитывается только у дня рождения.
  Gender? get _effectiveGender => _kind.hasGender ? _gender : null;

  ThemeData get _theme =>
      entryTheme(_kind, _effectiveGender, Theme.of(context).brightness);

  /// Диалоги открываются из контекста над AnimatedTheme — подкрашиваем их сами.
  Widget _themed(BuildContext _, Widget? child) =>
      Theme(data: _theme, child: child!);

  /// Год учитывается только когда введены все 4 цифры (и только у тех
  /// типов, где он есть).
  int? get _yearValue {
    if (!_kind.hasYear) return null;
    final t = _year.text.trim();
    return t.length == 4 ? int.tryParse(t) : null;
  }

  String? _validateYear(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty || !_kind.hasYear) return null;
    final y = int.tryParse(t);
    final now = DateTime.now();
    if (y == null || t.length != 4 || y < 1900 || y > now.year) {
      return 'Год от 1900 до ${now.year} или оставьте пустым';
    }
    if (_month == 2 && _day == 29 && !isLeapYear(y)) {
      return '$y — не високосный год';
    }
    if (DateTime(y, _month, _day).isAfter(now)) return 'Дата в будущем';
    return null;
  }

  Future<void> _pickFromCalendar() async {
    final now = DateTime.now();
    if (!_kind.hasYear) return _pickDayMonth(now);
    var initial = DateTime(_yearValue ?? 1990, _month,
        _day.clamp(1, daysInMonth(_month, _yearValue ?? 1990)));
    if (initial.isAfter(now)) initial = now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
      initialDatePickerMode: DatePickerMode.year,
      helpText: _dateLabel,
      builder: _themed,
    );
    if (picked == null) return;
    setState(() {
      _day = picked.day;
      _month = picked.month;
      _year.text = '${picked.year}';
    });
  }

  /// Праздник и событие без года: выбираем только день и месяц.
  Future<void> _pickDayMonth(DateTime now) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: occurrenceIn(now.year, _month, _day),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: _dateLabel,
      builder: _themed,
    );
    if (picked == null) return;
    setState(() {
      _day = picked.day;
      _month = picked.month;
    });
  }

  String get _dateLabel => switch (_kind) {
        EntryKind.birthday => 'Дата рождения',
        EntryKind.anniversary => 'Дата события',
        EntryKind.holiday || EntryKind.event => 'Дата (каждый год)',
      };

  /// Подпись под датой: возраст, число лет или сколько дней осталось.
  String _preview() {
    final now = DateTime.now();
    final y = _yearValue;
    final year = y != null && _validateYear(_year.text) == null ? y : null;
    final p = Person(
        id: '', kind: _kind, name: '', day: _day, month: _month, year: year);
    final days = p.daysUntil(now);
    final when = days == 1 ? 'завтра' : 'через $days ${daysWord(days)}';
    switch (_kind) {
      case EntryKind.birthday:
        if (year == null) return 'Возраст не известен — год рождения не указан';
        final age = p.ageAt(now)!;
        final turning = p.turningAge(now)!;
        final base = '$age ${yearsWord(age)}';
        final jubilee = isJubilee(turning) ? ' — юбилей 🎖' : '';
        if (days == 0) return '$base — сегодня день рождения!$jubilee 🎉';
        return '$base · $when исполнится $turning$jubilee';
      case EntryKind.anniversary:
        final turning = p.turningAge(now);
        if (year == null || turning == null || turning <= 0) {
          return days == 0
              ? 'Сегодня! 🎉 Укажите год, чтобы считать годы'
              : 'Будет $when · укажите год, чтобы считать годы';
        }
        final count = '$turning ${yearsWord(turning)}';
        final jubilee = isJubilee(turning) ? ' — юбилей 🎖' : '';
        if (days == 0) return 'Сегодня $count!$jubilee 🎉';
        return '$count будет $when$jubilee';
      case EntryKind.holiday:
      case EntryKind.event:
        return days == 0 ? 'Каждый год · сегодня! 🎉' : 'Каждый год · $when';
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final hasGender = _kind.hasGender;
    final person = Person(
      id: widget.person?.id ?? Person.newId(),
      kind: _kind,
      name: _name.text.trim(),
      day: _day,
      month: _month,
      year: !_kind.hasYear || _year.text.trim().isEmpty
          ? null
          : int.parse(_year.text.trim()),
      gender: hasGender ? _gender : null,
      nameGenitive: hasGender ? _nameGen : null,
      nameDative: hasGender ? _nameDat : null,
      comment: _comment.text.trim(),
      gifts: _gifts,
      daysBefore: _advance ? int.tryParse(_daysBefore.text.trim()) ?? 0 : 0,
    );
    Navigator.pop(context, EditResult.saved(person));
  }

  String? _autoDecline(NameCase c) =>
      declineName(_name.text.trim(), _gender, c);

  Future<void> _editDeclension() async {
    final name = _name.text.trim();
    final autoGen = _autoDecline(NameCase.genitive);
    final autoDat = _autoDecline(NameCase.dative);
    final result = await showDialog<_DeclensionResult>(
      context: context,
      builder: (ctx) => _themed(
          ctx,
          _DeclensionDialog(
              gen: _nameGen ?? autoGen ?? name,
              dat: _nameDat ?? autoDat ?? name)),
    );
    // Совпадает с автоматическим или пусто — храним null (склонять самим).
    String? manual(String? v, String? auto) {
      final t = v?.trim() ?? '';
      return t.isEmpty || t == auto ? null : t;
    }

    if (result != null && mounted) {
      setState(() {
        _nameGen = manual(result.gen, autoGen);
        _nameDat = manual(result.dat, autoDat);
      });
    }
  }

  Future<void> _openGifts() async {
    final result = await Navigator.push<List<Gift>>(
      context,
      MaterialPageRoute(
        builder: (_) => Theme(
          data: _theme,
          child: GiftsScreen(
              name: _name.text.trim().isEmpty
                  ? 'Новая запись'
                  : _name.text.trim(),
              gifts: _gifts),
        ),
      ),
    );
    if (result != null && mounted) setState(() => _gifts = result);
  }

  /// Неподаренные идеи мелкими плашками под сводкой: не больше
  /// [_maxChips], остальные — «+N».
  static const _maxChips = 4;

  Widget _giftChips(ThemeData theme) {
    final ideas = _gifts.where((g) => !g.given).map((g) => g.title).toList();
    if (ideas.isEmpty) return const SizedBox.shrink();
    final style = theme.textTheme.labelSmall
        ?.copyWith(color: theme.colorScheme.onPrimaryContainer);
    Widget chip(String text) => Container(
          constraints: const BoxConstraints(maxWidth: 140),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(text,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final t in ideas.take(_maxChips)) chip(t),
          if (ideas.length > _maxChips) chip('+${ideas.length - _maxChips}'),
        ],
      ),
    );
  }

  /// Сводка: «3 идеи · 1 подарена».
  String get _giftsSummary {
    final given = _gifts.where((g) => g.given).length;
    final active = _gifts.length - given;
    if (_gifts.isEmpty) return 'Пока нет идей';
    return [
      if (active > 0) '$active ${plural(active, 'идея', 'идеи', 'идей')}',
    ].join(' · ');
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _themed(
          ctx,
          AlertDialog(
            title: const Text('Удалить запись?'),
            content: Text(widget.person!.name),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Отмена')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Удалить')),
            ],
          )),
    );
    if (ok == true && mounted) {
      Navigator.pop(context, const EditResult.deleted());
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxDay = daysInMonth(_month);
    final theme = _theme;
    final zodiac = zodiacParts(_day, _month);
    final tinted = isTinted(_kind, _effectiveGender);
    final isPerson = _kind.hasGender;
    return AnimatedTheme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: tinted ? theme.colorScheme.primaryContainer : null,
          foregroundColor: tinted ? theme.colorScheme.onPrimaryContainer : null,
          title: Text(_isNew ? _kind.newTitle : 'Редактирование'),
          actions: [
            if (!_isNew)
              IconButton(
                tooltip: 'Удалить',
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _save,
          icon: const Icon(Icons.check),
          label: const Text('Сохранить'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              // Тип записи: от него зависят поля ниже и тексты уведомлений.
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final k in EntryKind.values)
                    ChoiceChip(
                      avatar: Text(k.emoji),
                      label: Text(k.label),
                      selected: _kind == k,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _kind = k),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                textCapitalization: isPerson
                    ? TextCapitalization.words
                    : TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: isPerson ? 'ФИО' : 'Название',
                  hintText: switch (_kind) {
                    EntryKind.birthday => null,
                    EntryKind.anniversary => 'Например: Свадьба Алексея и Татьяны',
                    EntryKind.holiday => 'Например: 8 Марта',
                    EntryKind.event => 'Например: Продлить ОСАГО',
                  },
                  prefixIcon:
                      Icon(isPerson ? Icons.person_outline : kindIcon(_kind)),
                  border: const OutlineInputBorder(),
                  // Ручное исправление склонения для уведомлений.
                  suffixIcon: !isPerson || _name.text.trim().isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Склонение имени',
                          icon: const Icon(Icons.spellcheck),
                          onPressed: _editDeclension,
                        ),
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? (isPerson ? 'Введите имя' : 'Введите название')
                    : null,
                // Имя изменилось — ручное склонение уже не подходит.
                onChanged: (_) => setState(() {
                  _nameGen = null;
                  _nameDat = null;
                }),
              ),
              if (isPerson) ...[
                const SizedBox(height: 16),
                SegmentedButton<Gender?>(
                  segments: const [
                    ButtonSegment(
                        value: Gender.male,
                        label: Text('М'),
                        icon: Icon(Icons.male)),
                    ButtonSegment(
                        value: Gender.female,
                        label: Text('Ж'),
                        icon: Icon(Icons.female)),
                    ButtonSegment(value: null, label: Text('Не указан')),
                  ],
                  selected: {_gender},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _gender = s.first),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(_dateLabel,
                      style: Theme.of(context).textTheme.titleSmall),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _pickFromCalendar,
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Календарь'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 84,
                    child: DropdownButtonFormField<int>(
                      value: _day,
                      decoration: const InputDecoration(
                          labelText: 'День', border: OutlineInputBorder()),
                      items: [
                        for (var d = 1; d <= maxDay; d++)
                          DropdownMenuItem(value: d, child: Text('$d')),
                      ],
                      onChanged: (v) => setState(() => _day = v!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _month,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Месяц', border: OutlineInputBorder()),
                      items: [
                        for (var m = 1; m <= 12; m++)
                          DropdownMenuItem(
                              value: m, child: Text(monthsNominative[m - 1])),
                      ],
                      onChanged: (v) => setState(() {
                        _month = v!;
                        _day = _day.clamp(1, daysInMonth(_month));
                      }),
                    ),
                  ),
                  if (_kind.hasYear) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 96,
                      child: TextFormField(
                        controller: _year,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Год',
                          hintText: 'необяз.',
                          border: OutlineInputBorder(),
                        ),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: _validateYear,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ],
              ),
              // Знак зодиака — просто подпись под датой, не поле ввода.
              if (isPerson)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: Row(
                    children: [
                      Text(zodiac.symbol,
                          style: TextStyle(
                              fontSize: 15, color: theme.colorScheme.primary)),
                      const SizedBox(width: 6),
                      Text(zodiac.name,
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              // Возраст (число лет, сколько осталось) — такая же подпись,
              // считается автоматически.
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(kindIcon(_kind),
                        size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(_preview(),
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    ),
                  ],
                ),
              ),
              // Скрытый комментарий не стирается: сохраняется как был.
              if (widget.settings.useComments) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _comment,
                  minLines: 2,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Комментарий',
                    hintText: 'Пожелания, заметки…',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              // Скрытые идеи не стираются: сохраняются как были.
              if (widget.settings.useGifts && _kind.hasGifts) ...[
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                    side: BorderSide(color: theme.colorScheme.outline),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.card_giftcard),
                    title: const Text('Идеи подарков'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_giftsSummary),
                        _giftChips(theme),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openGifts,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              // Функция выключена в настройках — скрываем, но значения
              // записи сохраняются как были.
              if (widget.settings.useAdvance) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Напомнить заранее'),
                  subtitle: Text(
                      'В сам день уведомление придёт в ${widget.settings.notifyTimeLabel} '
                      'в любом случае'),
                  value: _advance,
                  onChanged: (v) => setState(() => _advance = v),
                ),
                if (_advance)
                  TextFormField(
                    controller: _daysBefore,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'За сколько дней',
                      suffixText: 'дн.',
                      prefixIcon: Icon(Icons.card_giftcard),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 1 || n > 90) return 'От 1 до 90';
                      return null;
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Результат окна склонения: null-поля — «Автоматически».
typedef _DeclensionResult = ({String? gen, String? dat});

/// Окно «Склонение имени». Контроллеры живут вместе с окном: если удалить
/// их сразу после pop, поля ещё рисуются во время анимации закрытия.
class _DeclensionDialog extends StatefulWidget {
  final String gen;
  final String dat;
  const _DeclensionDialog({required this.gen, required this.dat});

  @override
  State<_DeclensionDialog> createState() => _DeclensionDialogState();
}

class _DeclensionDialogState extends State<_DeclensionDialog> {
  late final _gen = TextEditingController(text: widget.gen);
  late final _dat = TextEditingController(text: widget.dat);

  @override
  void dispose() {
    _gen.dispose();
    _dat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Склонение имени'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _gen,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'У кого?',
              helperText: '«день рождения у …»',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _dat,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Кому?',
              helperText: '«… исполнится 35 лет»',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop<_DeclensionResult>(
                context, (gen: null, dat: null)),
            child: const Text('Автоматически')),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена')),
        FilledButton(
            onPressed: () => Navigator.pop<_DeclensionResult>(
                context, (gen: _gen.text, dat: _dat.text)),
            child: const Text('Сохранить')),
      ],
    );
  }
}
