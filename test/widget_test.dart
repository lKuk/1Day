import 'package:bday_reminder/models/person.dart';
import 'package:bday_reminder/models/settings.dart';
import 'package:bday_reminder/services/birthday_events.dart';
import 'package:bday_reminder/utils/dates.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const p = Person(
      id: 'a', name: 'Иван', day: 15, month: 3, year: 1990, daysBefore: 3);

  test('возраст и ближайший день рождения', () {
    final now = DateTime(2026, 3, 10, 12);
    expect(p.ageAt(now), 35);
    expect(p.turningAge(now), 36);
    expect(p.daysUntil(now), 5);
    expect(p.ageAt(DateTime(2026, 3, 15)), 36);
  });

  test('29 февраля в невисокосный год празднуется 28-го', () {
    expect(occurrenceIn(2027, 2, 29), DateTime(2027, 2, 28));
    expect(occurrenceIn(2028, 2, 29), DateTime(2028, 2, 29));
  });

  test('пол сохраняется в JSON, старые записи без пола читаются', () {
    const f =
        Person(id: 'b', name: 'Анна', day: 1, month: 2, gender: Gender.female);
    expect(Person.fromJson(f.toJson()).gender, Gender.female);
    expect(Person.fromJson(p.toJson()).gender, isNull);
    expect(
        Person.fromJson({'name': 'Пётр', 'day': 1, 'month': 1}).gender, isNull);
  });

  test('юбилей и местоимения в уведомлениях', () {
    expect(isJubilee(50), isTrue);
    expect(isJubilee(51), isFalse);
    const anna = Person(
        id: 'c',
        name: 'Анна',
        day: 15,
        month: 3,
        year: 1976,
        gender: Gender.female);
    final e = buildEvents([anna], DateTime(2026, 3, 1))
        .firstWhere((e) => e.kind == EventKind.birthday);
    final t = e.texts(e.fireAt);
    expect(t.title, contains('юбилей'));
    expect(t.body, contains('поздравить её!'));
    // Без пола — без местоимения.
    final ivan = buildEvents([p], DateTime(2026, 3, 1))
        .firstWhere((e) => e.kind == EventKind.birthday);
    expect(ivan.texts(ivan.fireAt).body, contains('поздравить!'));
  });

  test('знак зодиака', () {
    expect(zodiacSign(19, 1), '♑ Козерог');
    expect(zodiacSign(20, 1), '♒ Водолей');
    expect(zodiacSign(23, 7), '♌ Лев');
    expect(zodiacSign(29, 2), '♓ Рыбы');
    expect(zodiacSign(21, 12), '♐ Стрелец');
    expect(zodiacSign(22, 12), '♑ Козерог');
  });

  test('идеи подарков: сохранение и подсказка в напоминании', () {
    final g = Person(
        id: 'g',
        name: 'Анна',
        day: 15,
        month: 3,
        gender: Gender.female,
        daysBefore: 3,
        gifts: [
          const Gift('Книга'),
          const Gift('Шарф').toggled(DateTime(2025))
        ]);
    final restored = Person.fromJson(g.toJson());
    expect(restored.gifts.map((x) => x.title), ['Книга', 'Шарф']);
    expect(restored.gifts[1].givenYear, 2025);
    final e = buildEvents([g], DateTime(2026, 3, 1))
        .firstWhere((e) => e.kind == EventKind.warning);
    final body = e.texts(e.fireAt).body;
    expect(body, contains('Идеи подарков: Книга'));
    expect(body, isNot(contains('Шарф')));
    final off = buildEvents(
            [g], DateTime(2026, 3, 1), const AppSettings(useGifts: false))
        .firstWhere((e) => e.kind == EventKind.warning);
    expect(off.texts(off.fireAt).body, isNot(contains('Идеи подарков')));
  });

  test('напоминания заранее отключаются настройкой', () {
    final on = buildEvents([p], DateTime(2026, 3, 1));
    final off = buildEvents(
        [p], DateTime(2026, 3, 1), const AppSettings(useAdvance: false));
    expect(on.any((e) => e.kind == EventKind.warning), isTrue);
    expect(off.any((e) => e.kind == EventKind.warning), isFalse);
    expect(off.any((e) => e.kind == EventKind.birthday), isTrue);
    expect(AppSettings.fromJson({}).useAdvance, isTrue);
  });

  test('комментарий в уведомлении отключается настройкой', () {
    const c =
        Person(id: 'k', name: 'Анна', day: 15, month: 3, comment: 'Любит розы');
    String body(AppSettings s) {
      final e = buildEvents([c], DateTime(2026, 3, 1), s)
          .firstWhere((e) => e.kind == EventKind.birthday);
      return e.texts(e.fireAt).body;
    }

    expect(body(const AppSettings()), contains('Любит розы'));
    expect(body(const AppSettings(useComments: false)),
        isNot(contains('Любит розы')));
    expect(AppSettings.fromJson({}).useComments, isTrue);
    expect(AppSettings.fromJson({}).soundEnabled, isFalse);
    expect(AppSettings.fromJson({}).vibrate, isFalse);
    expect(
        AppSettings.fromJson(const AppSettings(vibrate: true).toJson()).vibrate,
        isTrue);
    expect(AppSettings.fromJson({}).listTitle, '1День');
    expect(AppSettings.fromJson({'listTitle': '  '}).listTitle, '1День');
    // Прежний заголовок по умолчанию меняется на новое название.
    expect(AppSettings.fromJson({'listTitle': 'Дни рождения'}).listTitle,
        '1День');
    expect(
        AppSettings.fromJson(const AppSettings(listTitle: 'Семья').toJson())
            .listTitle,
        'Семья');
    final snd = AppSettings.fromJson(const AppSettings(
            soundEnabled: true, soundUri: 'content://x/1', soundTitle: 'Звон')
        .toJson());
    expect((snd.soundEnabled, snd.soundUri, snd.soundTitle),
        (true, 'content://x/1', 'Звон'));
  });

  test('склонения', () {
    expect(yearsWord(1), 'год');
    expect(yearsWord(3), 'года');
    expect(yearsWord(11), 'лет');
    expect(yearsWord(21), 'год');
    expect(daysWord(5), 'дней');
  });

  test('события: предупреждение и поздравление в 7:00', () {
    final events = buildEvents([p], DateTime(2026, 3, 1));
    final first = events.take(2).toList();
    expect(first[0].kind, EventKind.warning);
    expect(first[0].fireAt, DateTime(2026, 3, 12, kDefaultNotifyHour));
    expect(first[1].kind, EventKind.birthday);
    expect(first[1].fireAt, DateTime(2026, 3, 15, kDefaultNotifyHour));
    expect(first[1].texts(first[1].fireAt).body, contains('36 лет'));
  });

  test('время уведомлений берётся из настроек', () {
    const s = AppSettings(notifyHour: 21, notifyMinute: 30);
    final e = buildEvents([p], DateTime(2026, 3, 1), s)
        .firstWhere((e) => e.kind == EventKind.birthday);
    expect(e.fireAt, DateTime(2026, 3, 15, 21, 30));
    expect(AppSettings.fromJson({}).notifyTimeLabel, '7:00');
    expect(AppSettings.fromJson(s.toJson()).notifyTimeLabel, '21:30');
    expect(AppSettings.fromJson({}).themeMode, ThemeMode.system);
    expect(AppSettings.fromJson({}).defaultAdvance, isTrue);
    expect(AppSettings.fromJson({}).defaultDaysBefore, 3);
    final adv = AppSettings.fromJson(
        const AppSettings(defaultAdvance: false, defaultDaysBefore: 7)
            .toJson());
    expect((adv.defaultAdvance, adv.defaultDaysBefore), (false, 7));
    expect(
        AppSettings.fromJson(
                const AppSettings(themeMode: ThemeMode.dark).toJson())
            .themeMode,
        ThemeMode.dark);
  });

  test('пропущенное поздравление актуально ещё несколько дней', () {
    final e = buildEvents([p], DateTime(2026, 3, 17))
        .firstWhere((e) => e.kind == EventKind.birthday);
    expect(e.birthday, DateTime(2026, 3, 15));
    expect(e.texts(DateTime(2026, 3, 17)).title, contains('Пропущенный'));
  });
}
