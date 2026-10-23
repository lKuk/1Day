import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/person.dart';
import '../models/settings.dart';
import '../utils/dates.dart';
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
  late final TextEditingController _daysBefore;
  late int _day;
  late int _month;
  late bool _advance;
  Gender? _gender;

  bool get _isNew => widget.person == null;

  @override
  void initState() {
    super.initState();
    final p = widget.person;
    final now = DateTime.now();
    _name = TextEditingController(text: p?.name ?? '');
    _year = TextEditingController(text: p?.year?.toString() ?? '');
    _comment = TextEditingController(text: p?.comment ?? '');
    final before = p?.daysBefore ?? 3;
    _daysBefore = TextEditingController(text: '${before > 0 ? before : 3}');
    _day = p?.day ?? now.day;
    _month = p?.month ?? now.month;
    _advance = before > 0;
    _gender = p?.gender;
  }

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    _comment.dispose();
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
      return '— (год рождения не указан)';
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
    final person = Person(
      id: widget.person?.id ?? Person.newId(),
      name: _name.text.trim(),
      day: _day,
      month: _month,
      year: _year.text.trim().isEmpty ? null : int.parse(_year.text.trim()),
      gender: _gender,
      comment: _comment.text.trim(),
      daysBefore: _advance ? int.tryParse(_daysBefore.text.trim()) ?? 0 : 0,
    );
    Navigator.pop(context, EditResult.saved(person));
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
              ),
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
              const SizedBox(height: 16),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Возраст (рассчитывается автоматически)',
                  prefixIcon: Icon(Icons.cake_outlined),
                  border: OutlineInputBorder(),
                ),
                child: Text(_agePreview()),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _comment,
                minLines: 2,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Комментарий',
                  hintText: 'Идеи подарков, пожелания, заметки…',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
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
