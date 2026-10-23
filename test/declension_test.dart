import 'package:bday_reminder/models/person.dart';
import 'package:bday_reminder/services/birthday_events.dart';
import 'package:bday_reminder/utils/declension.dart';
import 'package:flutter_test/flutter_test.dart';

const m = Gender.male;
const f = Gender.female;

void main() {
  // (ФИО, пол, «у кого?», «кому?»); null — склонять нельзя, нужна запасная фраза.
  const cases = <(String, Gender?, String?, String?)>[
    // Имена
    ('Анна', f, 'Анны', 'Анне'),
    ('Ольга', f, 'Ольги', 'Ольге'),
    ('Мария', f, 'Марии', 'Марии'),
    ('Наталья', f, 'Натальи', 'Наталье'),
    ('Любовь', f, 'Любови', 'Любови'),
    ('Нелли', f, 'Нелли', 'Нелли'),
    ('Сергей', m, 'Сергея', 'Сергею'),
    ('Игорь', m, 'Игоря', 'Игорю'),
    ('Павел', m, 'Павла', 'Павлу'),
    ('Лев', m, 'Льва', 'Льву'),
    ('Пётр', m, 'Петра', 'Петру'),
    ('Илья', m, 'Ильи', 'Илье'),
    ('Никита', m, 'Никиты', 'Никите'),
    // Фамилия + имя в любом порядке, отчество
    ('Анна Петрова', f, 'Анны Петровой', 'Анне Петровой'),
    ('Петрова Анна', f, 'Петровой Анны', 'Петровой Анне'),
    ('Иван Петров', m, 'Ивана Петрова', 'Ивану Петрову'),
    ('Ковальчук Игорь', m, 'Ковальчука Игоря', 'Ковальчуку Игорю'),
    ('Анна Ковальчук', f, 'Анны Ковальчук', 'Анне Ковальчук'),
    ('Иван Шевченко', m, 'Ивана Шевченко', 'Ивану Шевченко'),
    ('Иван Белых', m, 'Ивана Белых', 'Ивану Белых'),
    ('Толстой Лев', m, 'Толстого Льва', 'Толстому Льву'),
    ('Даша Белая', f, 'Даши Белой', 'Даше Белой'),
    (
      'Иванов Иван Иванович',
      null,
      'Иванова Ивана Ивановича',
      'Иванову Ивану Ивановичу'
    ),
    (
      'Иванова Анна Сергеевна',
      null,
      'Ивановой Анны Сергеевны',
      'Ивановой Анне Сергеевне'
    ),
    (
      'Александр Сергеевич Пушкин',
      null,
      'Александра Сергеевича Пушкина',
      'Александру Сергеевичу Пушкину'
    ),
    ('Ирина Ивановна', null, 'Ирины Ивановны', 'Ирине Ивановне'),
    // Двойные
    ('Анна-Мария', f, 'Анны-Марии', 'Анне-Марии'),
    (
      'Римский-Корсаков Николай',
      m,
      'Римского-Корсакова Николая',
      'Римскому-Корсакову Николаю'
    ),
    // Роли и пометки
    ('Мама', f, 'Мамы', 'Маме'),
    ('Бабушка Нина', f, 'Бабушки Нины', 'Бабушке Нине'),
    ('Коля (работа)', m, 'Коли (работа)', 'Коле (работа)'),
    ('Маша 🌸', null, 'Маши 🌸', 'Маше 🌸'),
    // Пол не указан: склоняем, только если от пола не зависит
    ('Анна', null, 'Анны', 'Анне'),
    ('Саша', null, 'Саши', 'Саше'),
    ('Женя', null, 'Жени', 'Жене'),
    ('Сергей', null, null, null),
    ('Олег Сидоров', null, null, null),
    ('Ирина Иванова', null, null, null),
    // Не склоняем
    ('John', m, null, null),
    ('Анна Мария Петрова Водкина', f, null, null),
  ];

  for (final (name, gender, gen, dat) in cases) {
    test('$name [${gender?.code ?? '-'}]', () {
      expect(declineName(name, gender, NameCase.genitive), gen);
      expect(declineName(name, gender, NameCase.dative), dat);
    });
  }

  group('тексты уведомлений', () {
    String body(Person p, EventKind kind, DateTime now) {
      final e = buildEvents([p], now).firstWhere((e) => e.kind == kind);
      return e.texts(now).body;
    }

    test('склонённое имя', () {
      const p = Person(
          id: 'a',
          name: 'Анна',
          day: 15,
          month: 3,
          year: 1990,
          gender: f,
          daysBefore: 3);
      expect(body(p, EventKind.warning, DateTime(2026, 3, 12, 8)),
          contains('Анне исполнится 36 лет'));
      expect(body(p, EventKind.birthday, DateTime(2026, 3, 15, 8)),
          contains('Анне исполняется 36 лет'));
      expect(body(p, EventKind.birthday, DateTime(2026, 3, 17, 8)),
          contains('был день рождения у Анны'));
    });

    test('без склонения — имя в именительном, без «у Сергей»', () {
      const p = Person(id: 'b', name: 'Сергей', day: 15, month: 3);
      final today = body(p, EventKind.birthday, DateTime(2026, 3, 15, 8));
      expect(today, contains('Сегодня день рождения: Сергей.'));
      expect(today, isNot(contains('у Сергей')));
    });

    test('ручное исправление важнее правил', () {
      const p = Person(
          id: 'c',
          name: 'Дюма',
          day: 15,
          month: 3,
          gender: m,
          nameGenitive: 'Дюма',
          nameDative: 'Дюма');
      expect(body(p, EventKind.birthday, DateTime(2026, 3, 15, 8)),
          contains('день рождения у Дюма.'));
      final restored = Person.fromJson(p.toJson());
      expect(restored.nameGenitive, 'Дюма');
      expect(
          Person.fromJson({'name': 'Анна', 'day': 1, 'month': 1}).nameGenitive,
          isNull);
    });
  });
}
