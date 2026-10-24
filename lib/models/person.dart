import 'dart:math';

import '../utils/dates.dart';
import '../utils/declension.dart';

/// Тип записи. От него зависят поля редактора и тексты уведомлений.
enum EntryKind {
  birthday('b', 'День рождения', 'Дни рождения', '🎂', 'Новый день рождения'),
  anniversary('a', 'Годовщина', 'Годовщины', '💍', 'Новая годовщина'),
  holiday('h', 'Праздник', 'Праздники', '🎊', 'Новый праздник'),
  event('e', 'Событие', 'События', '📌', 'Новое событие');

  final String code;
  final String label;
  final String pluralLabel;
  final String emoji;

  /// Заголовок редактора для новой записи.
  final String newTitle;
  const EntryKind(
      this.code, this.label, this.pluralLabel, this.emoji, this.newTitle);

  /// Год: рождения или самого события — от него считается «N лет».
  bool get hasYear => this == birthday || this == anniversary;

  /// Пол и склонение имени — только у людей.
  bool get hasGender => this == birthday;

  /// Идеи подарков: к дню рождения, годовщине и празднику.
  bool get hasGifts => this != event;

  /// Сколько дней после даты ещё показывать пропущенное уведомление
  /// (0 — только в сам день).
  int get graceDays => switch (this) {
        birthday || anniversary => 3,
        holiday => 0,
        event => 1,
      };

  static EntryKind fromCode(Object? c) {
    for (final k in values) {
      if (k.code == c) return k;
    }
    return birthday; // старые записи без типа — дни рождения
  }
}

/// Пол необязателен; от него зависит цвет записи.
enum Gender {
  male('m'),
  female('f');

  final String code;
  const Gender(this.code);

  static Gender? fromCode(Object? c) {
    for (final g in values) {
      if (g.code == c) return g;
    }
    return null;
  }
}

/// Идея подарка. [givenYear] — год, когда подарено (null — ещё не подарено).
class Gift {
  final String title;
  final int? givenYear;

  const Gift(this.title, {this.givenYear});

  bool get given => givenYear != null;

  Gift toggled(DateTime now) => Gift(title, givenYear: given ? null : now.year);

  Map<String, dynamic> toJson() =>
      {'t': title, if (givenYear != null) 'y': givenYear};

  static Gift? fromJson(Object? j) {
    if (j is! Map) return null;
    final title = (j['t'] ?? '').toString().trim();
    if (title.isEmpty) return null;
    return Gift(title, givenYear: (j['y'] as num?)?.toInt());
  }
}

/// Запись списка: день рождения, годовщина, праздник или событие.
/// Для всех типов, кроме дня рождения, [name] — название.
class Person {
  final String id;
  final EntryKind kind;
  final String name;
  final int day;
  final int month;

  /// Год рождения (у годовщины — год события) необязателен.
  final int? year;
  final Gender? gender;

  /// Склонение, исправленное вручную: «у кого?» и «кому?».
  /// null — склонять автоматически.
  final String? nameGenitive;
  final String? nameDative;
  final String comment;

  /// Идеи подарков.
  final List<Gift> gifts;

  /// За сколько дней предупредить заранее (0 — не предупреждать).
  final int daysBefore;

  const Person({
    required this.id,
    this.kind = EntryKind.birthday,
    required this.name,
    required this.day,
    required this.month,
    this.year,
    this.gender,
    this.nameGenitive,
    this.nameDative,
    this.comment = '',
    this.gifts = const [],
    this.daysBefore = 0,
  });

  static String newId() {
    final rnd = Random().nextInt(1 << 32).toRadixString(36);
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}$rnd';
  }

  DateTime nextBirthday(DateTime now) => nextOccurrence(month, day, now);

  int daysUntil(DateTime now) => daysBetween(now, nextBirthday(now));

  /// Текущий возраст (полных лет).
  int? ageAt(DateTime now) => ageOn(year, month, day, now);

  /// Сколько исполнится в ближайший день рождения.
  int? turningAge(DateTime now) =>
      year == null ? null : nextBirthday(now).year - year!;

  /// «у кого?» / «кому?»; null — если уверенно просклонять нельзя.
  String? get genitiveName =>
      nameGenitive ?? declineName(name, gender, NameCase.genitive);
  String? get dativeName =>
      nameDative ?? declineName(name, gender, NameCase.dative);

  String get dateLabel =>
      formatDayMonth(day, month) + (year != null ? ' $year' : '');

  Map<String, dynamic> toJson() => {
        'id': id,
        if (kind != EntryKind.birthday) 'kind': kind.code,
        'name': name,
        'day': day,
        'month': month,
        'year': year,
        'gender': gender?.code,
        if (nameGenitive != null) 'nameGen': nameGenitive,
        if (nameDative != null) 'nameDat': nameDative,
        'comment': comment,
        if (gifts.isNotEmpty) 'gifts': gifts.map((g) => g.toJson()).toList(),
        'daysBefore': daysBefore,
      };

  factory Person.fromJson(Map<String, dynamic> j) {
    final kind = EntryKind.fromCode(j['kind']);
    final name = (j['name'] ?? '').toString().trim();
    final day = (j['day'] as num?)?.toInt();
    final month = (j['month'] as num?)?.toInt();
    final year = kind.hasYear ? (j['year'] as num?)?.toInt() : null;
    if (name.isEmpty ||
        day == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > daysInMonth(month, year)) {
      throw FormatException('Некорректная запись: $j');
    }
    return Person(
      id: (j['id'] as String?)?.trim().isNotEmpty == true
          ? j['id'] as String
          : newId(),
      kind: kind,
      name: name,
      day: day,
      month: month,
      year: year,
      gender: kind.hasGender ? Gender.fromCode(j['gender']) : null,
      nameGenitive: kind.hasGender ? _optString(j['nameGen']) : null,
      nameDative: kind.hasGender ? _optString(j['nameDat']) : null,
      comment: (j['comment'] ?? '').toString(),
      gifts: [
        for (final g in (j['gifts'] as List?) ?? const [])
          if (Gift.fromJson(g) case final gift?) gift,
      ],
      daysBefore: ((j['daysBefore'] as num?)?.toInt() ?? 0).clamp(0, 365),
    );
  }

  static String? _optString(Object? v) {
    final t = v?.toString().trim() ?? '';
    return t.isEmpty ? null : t;
  }
}
