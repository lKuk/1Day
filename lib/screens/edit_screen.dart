import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/person.dart';
import '../models/settings.dart';
import '../utils/dates.dart';
import '../utils/declension.dart';
import '../utils/theme.dart';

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

  final AppSettings settings;
  const EditPersonScreen({super.key, this.person, required this.settings});

  @override
  State<EditPersonScreen> createState() => _EditPersonScreenState();
}

class _EditPersonScreenState extends State<EditPersonScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _year;
  late final TextEditingController _comment;
  final _newGift = TextEditingController();
  late List<Gift> _gifts;
  late final TextEditingController _daysBefore;
  late int _day;
  late int _month;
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
    _newGift.dispose();
    _daysBefore.dispose();
    super.dispose();
  }

  ThemeData get _theme => genderTheme(_gender, Theme.of(context).brightness);

  /// Диалоги открываются из контекста над AnimatedTheme — подкрашиваем их сами.
  Widget _themed(BuildContext _, Widget? child) =>
      Theme(data: _theme, child: child!);

  /// Год учитывается только когда введены все 4 цифры.
  int? get _yearValue {
    final t = _year.text.trim();
    return t.length == 4 ? int.tryParse(t) : null;
  }

  String? _validateYear(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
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
    var initial = DateTime(_yearValue ?? 1990, _month,
        _day.clamp(1, daysInMonth(_month, _yearValue ?? 1990)));
    if (initial.isAfter(now)) initial = now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Дата рождения',
      builder: _themed,
    );
    if (picked == null) return;
    setState(() {
      _day = picked.day;
      _month = picked.month;
      _year.text = '${picked.year}';
    });
  }

  String _agePreview() {
    final y = _yearValue;
    if (y == null || _validateYear(_year.text) != null) {
      return 'Возраст не известен — год рождения не указан';
    }
    final p = Person(id: '', name: '', day: _day, month: _month, year: y);
    final now = DateTime.now();
    final age = p.ageAt(now)!;
    final turning = p.turningAge(now)!;
    final days = p.daysUntil(now);
    final base = '$age ${yearsWord(age)}';
    final jubilee = isJubilee(turning) ? ' — юбилей 🎖' : '';
    if (days == 0) return '$base — сегодня день рождения!$jubilee 🎉';
    return '$base · через $days ${daysWord(days)} исполнится $turning$jubilee';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    // Вписанная, но не добавленная «+» идея не теряется.
    final pending = _newGift.text.trim();
    if (pending.isNotEmpty) _gifts.add(Gift(pending));
    final person = Person(
      id: widget.person?.id ?? Person.newId(),
      name: _name.text.trim(),
      day: _day,
      month: _month,
      year: _year.text.trim().isEmpty ? null : int.parse(_year.text.trim()),
      gender: _gender,
      nameGenitive: _nameGen,
      nameDative: _nameDat,
      comment: _comment.text.trim(),
      gifts: _gifts,
      daysBefore: _advance ? int.tryParse(_daysBefore.text.trim()) ?? 0 : 0,
    );
    Navigator.pop(context, EditResult.saved(person));
  }

  String? _autoDecline(NameCase c) =>
      declineName(_name.text.trim(), _gender, c);

  /// Подсказка под ФИО: как имя будет выглядеть в уведомлениях.
  Widget _declensionHint(ThemeData theme) {
    final name = _name.text.trim();
    if (name.isEmpty) return const SizedBox.shrink();
    final gen = _nameGen ?? _autoDecline(NameCase.genitive);
    final dat = _nameDat ?? _autoDecline(NameCase.dative);
    final manual = _nameGen != null || _nameDat != null;
    final text = gen != null && dat != null
        ? 'В уведомлениях: «у $gen», «$dat исполнится…»'
            '${manual ? ' (вручную)' : ''}'
        : 'Склонение не определено — в уведомлениях имя будет как есть'
            '${_gender == null ? '. Укажите пол, чтобы склонять точнее' : ''}';
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(text,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          IconButton(
            tooltip: 'Исправить склонение',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: _editDeclension,
          ),
        ],
      ),
    );
  }

  Future<void> _editDeclension() async {
    final name = _name.text.trim();
    final autoGen = _autoDecline(NameCase.genitive);
    final autoDat = _autoDecline(NameCase.dative);
    final gen = TextEditingController(text: _nameGen ?? autoGen ?? name);
    final dat = TextEditingController(text: _nameDat ?? autoDat ?? name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _themed(
          ctx,
          AlertDialog(
            title: const Text('Склонение имени'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: gen,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'У кого?',
                    helperText: '«день рождения у …»',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: dat,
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
                  onPressed: () => Navigator.pop(ctx, 'auto'),
                  child: const Text('Автоматически')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Отмена')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, 'save'),
                  child: const Text('Сохранить')),
            ],
          )),
    );
    // Совпадает с автоматическим или пусто — храним null (склонять самим).
    String? manual(String v, String? auto) {
      final t = v.trim();
      return t.isEmpty || t == auto ? null : t;
    }

    if (result != null && mounted) {
      setState(() {
        _nameGen = result == 'save' ? manual(gen.text, autoGen) : null;
        _nameDat = result == 'save' ? manual(dat.text, autoDat) : null;
      });
    }
    gen.dispose();
    dat.dispose();
  }

  void _addGift() {
    final t = _newGift.text.trim();
    if (t.isEmpty) return;
    setState(() => _gifts.add(Gift(t)));
    _newGift.clear();
  }

  /// Идеи подарков: сначала неподаренные, подаренные — зачёркнутые, внизу.
  Widget _giftsSection(ThemeData theme) {
    final order = [
      for (var i = 0; i < _gifts.length; i++)
        if (!_gifts[i].given) i,
      for (var i = 0; i < _gifts.length; i++)
        if (_gifts[i].given) i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Идеи подарков', style: theme.textTheme.titleSmall),
        for (final i in order)
          Row(
            children: [
              Checkbox(
                value: _gifts[i].given,
                onChanged: (_) => setState(
                    () => _gifts[i] = _gifts[i].toggled(DateTime.now())),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _gifts[i].title,
                      style: _gifts[i].given
                          ? TextStyle(
                              decoration: TextDecoration.lineThrough,
                              color: theme.colorScheme.onSurfaceVariant)
                          : null,
                    ),
                    if (_gifts[i].given)
                      Text('подарено в ${_gifts[i].givenYear}',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Удалить идею',
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => setState(() => _gifts.removeAt(i)),
              ),
            ],
          ),
        const SizedBox(height: 4),
        TextField(
          controller: _newGift,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'Добавить идею подарка',
            prefixIcon: const Icon(Icons.card_giftcard),
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Добавить',
              icon: const Icon(Icons.add),
              onPressed: _addGift,
            ),
          ),
          onSubmitted: (_) => _addGift(),
        ),
      ],
    );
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
    return AnimatedTheme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor:
              _gender == null ? null : theme.colorScheme.primaryContainer,
          foregroundColor:
              _gender == null ? null : theme.colorScheme.onPrimaryContainer,
          title: Text(_isNew ? 'Новый день рождения' : 'Редактирование'),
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
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'ФИО',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Введите имя' : null,
                // Имя изменилось — ручное склонение уже не подходит.
                onChanged: (_) => setState(() {
                  _nameGen = null;
                  _nameDat = null;
                }),
              ),
              _declensionHint(theme),
              const SizedBox(height: 8),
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Дата рождения',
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
              ),
              // Знак зодиака — просто подпись под датой, не поле ввода.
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
              // Возраст — такая же подпись, считается автоматически.
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.cake_outlined,
                        size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(_agePreview(),
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    ),
                  ],
                ),
              ),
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
              const SizedBox(height: 16),
              _giftsSection(theme),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Напомнить заранее'),
                subtitle: Text(
                    'В день рождения уведомление придёт в ${widget.settings.notifyTimeLabel} '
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
          ),
        ),
      ),
    );
  }
}
