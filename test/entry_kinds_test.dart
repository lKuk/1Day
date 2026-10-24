import 'package:bday_reminder/models/person.dart';
import 'package:bday_reminder/services/birthday_events.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BirthdayEvent eventOf(Person p, EventKind kind, DateTime now) =>
      buildEvents([p], now).firstWhere((e) => e.kind == kind);

  test('тип сохраняется в JSON, старые записи — дни рождения', () {
    const h = Person(
        id: 'h', kind: EntryKind.holiday, name: '8 Марта', day: 8, month: 3);
    expect(Person.fromJson(h.toJson()).kind, EntryKind.holiday);
    expect(Person.fromJson({'name': 'Пётр', 'day': 1, 'month': 1}).kind,
        EntryKind.birthday);
    // У дня рождения поле не пишется — старые копии остаются как были.
    expect(
        const Person(id: 'b', name: 'Пётр', day: 1, month: 1)
            .toJson()
            .containsKey('kind'),
        isFalse);
    // Неизвестный тип из будущей версии — не теряем запись.
    expect(
        Person.fromJson({'kind': '?', 'name': 'X', 'day': 1, 'month': 1}).kind,
        EntryKind.birthday);
  });

  test('у праздника и события нет года и пола', () {
    final p = Person.fromJson({
      'kind': 'e',
      'name': 'ОСАГО',
      'day': 10,
      'month': 5,
      'year': 2020,
      'gender': 'm',
    });
    expect(p.year, isNull);
    expect(p.gender, isNull);
  });

  test('годовщина: число лет и юбилей', () {
    const w = Person(
        id: 'w',
        kind: EntryKind.anniversary,
        name: 'Свадьба Алексея и Татьяны',
        day: 20,
        month: 6,
        year: 2016,
        daysBefore: 3);
    final warn = eventOf(w, EventKind.warning, DateTime(2026, 6, 1));
    final t = warn.texts(warn.fireAt);
    expect(t.title, '💍 Скоро годовщина: Свадьба Алексея и Татьяны');
    expect(
        t.body,
        contains('Через 3 дня (29 сентября) — Свадьба Алексея и Татьяны, '
            '10 лет — юбилей!'));
    final day = eventOf(w, EventKind.birthday, DateTime(2026, 6, 1));
    expect(day.texts(day.fireAt).title, '🎖 Сегодня юбилей!');
    expect(
        day.texts(DateTime(2026, 6, 22, 8)).title, '💍 Пропущенная годовщина');
  });

  test('праздник: тексты и пропущенный не показывается на следующий день', () {
    const h = Person(
        id: 'h',
        kind: EntryKind.holiday,
        name: '8 Марта',
        day: 8,
        month: 3,
        daysBefore: 5,
        gifts: [Gift('Цветы')]);
    final warn = eventOf(h, EventKind.warning, DateTime(2026, 3, 1));
    final w = warn.texts(warn.fireAt);
    expect(w.title, '🎊 Скоро праздник: 8 Марта');
    expect(w.body, contains('Через 5 дней (8 марта) — 8 Марта.'));
    expect(w.body, contains('Идеи подарков: Цветы'));
    final day = eventOf(h, EventKind.birthday, DateTime(2026, 3, 1));
    expect(day.texts(day.fireAt).title, '🎊 Сегодня праздник!');
    expect(day.isRelevant(DateTime(2026, 3, 8, 20)), isTrue);
    expect(day.isRelevant(DateTime(2026, 3, 9, 8)), isFalse);
  });

  test('событие: без подарков, пропущенное актуально ещё день', () {
    const e = Person(
        id: 'e',
        kind: EntryKind.event,
        name: 'Продлить ОСАГО',
        day: 10,
        month: 5,
        daysBefore: 7,
        gifts: [Gift('Не должно попасть')]);
    final warn = eventOf(e, EventKind.warning, DateTime(2026, 5, 1));
    final w = warn.texts(warn.fireAt);
    expect(w.title, '📌 Скоро: Продлить ОСАГО');
    expect(w.body, 'Через 7 дней (10 мая) — Продлить ОСАГО.');
    final day = eventOf(e, EventKind.birthday, DateTime(2026, 5, 1));
    expect(day.texts(day.fireAt).body, 'Не забудьте: Продлить ОСАГО.');
    expect(day.isRelevant(DateTime(2026, 5, 11, 20)), isTrue);
    expect(day.isRelevant(DateTime(2026, 5, 12, 8)), isFalse);
    expect(day.texts(DateTime(2026, 5, 11, 8)).title, '📌 Пропущенное событие');
  });
}
