import 'dart:math';

import '../utils/dates.dart';
import '../utils/declension.dart';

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

class Person {
  final String id;
  final String name;
  final int day;
  final int month;

  /// Год рождения необязателен.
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
    final name = (j['name'] ?? '').toString().trim();
    final day = (j['day'] as num?)?.toInt();
    final month = (j['month'] as num?)?.toInt();
    final year = (j['year'] as num?)?.toInt();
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
      name: name,
      day: day,
      month: month,
      year: year,
      gender: Gender.fromCode(j['gender']),
      nameGenitive: _optString(j['nameGen']),
      nameDative: _optString(j['nameDat']),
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
