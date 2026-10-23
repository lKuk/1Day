import 'dart:math';

import '../utils/dates.dart';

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

class Person {
  final String id;
  final String name;
  final int day;
  final int month;

  /// Год рождения необязателен.
  final int? year;
  final Gender? gender;
  final String comment;
  final bool remind;

  /// За сколько дней предупредить заранее (0 — не предупреждать).
  final int daysBefore;

  const Person({
    required this.id,
    required this.name,
    required this.day,
    required this.month,
    this.year,
    this.gender,
    this.comment = '',
    this.remind = true,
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

  String get dateLabel =>
      formatDayMonth(day, month) + (year != null ? ' $year' : '');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'day': day,
        'month': month,
        'year': year,
        'gender': gender?.code,
        'comment': comment,
        'remind': remind,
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
      comment: (j['comment'] ?? '').toString(),
      remind: j['remind'] as bool? ?? true,
      daysBefore: ((j['daysBefore'] as num?)?.toInt() ?? 0).clamp(0, 365),
    );
  }
}
