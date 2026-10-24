import 'dart:convert';

import '../models/person.dart';
import '../models/settings.dart';
import '../utils/dates.dart';

enum EventKind { warning, birthday }

/// Сколько дней после даты ещё показывать пропущенное поздравление.
const int kMissedBirthdayGraceDays = 3;

/// Стабильный id уведомления из строкового ключа (FNV-1a, 31 бит).
int notificationIdFor(String key) {
  var h = 0x811c9dc5;
  for (final c in utf8.encode(key)) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

/// Одно конкретное уведомление: предупреждение или поздравление
/// для определённого дня рождения определённого года.
class BirthdayEvent {
  final Person person;
  final EventKind kind;

  /// Дата дня рождения (без времени).
  final DateTime birthday;

  /// Момент показа (время из настроек, локальное).
  final DateTime fireAt;

  /// Добавлять ли комментарий записи в текст (настройка «Комментарии»).
  final bool withComment;

  /// Добавлять ли идеи подарков (настройка «Идеи подарков»).
  final bool withGifts;

  BirthdayEvent(this.person, this.kind, this.birthday, this.fireAt,
      {this.withComment = true, this.withGifts = true});

  String get key =>
      '${person.id}|${kind.name}|${birthday.year}-${birthday.month}-${birthday.day}';

  int get id => notificationIdFor(key);

  /// Имеет ли смысл показывать уведомление в момент [now], если оно опоздало.
  bool isRelevant(DateTime now) {
    if (kind == EventKind.warning) return now.isBefore(birthday);
    final end = DateTime(birthday.year, birthday.month,
        birthday.day + kMissedBirthdayGraceDays + 1);
    return now.isBefore(end);
  }

  /// Заголовок и текст уведомления с точки зрения даты [at].
  ({String title, String body}) texts(DateTime at) {
    final name = person.name;
    final age = person.year == null ? null : birthday.year - person.year!;
    final dateStr = formatDayMonth(birthday.day, birthday.month);
    final note = !withComment || person.comment.trim().isEmpty
        ? ''
        : '\n📝 ${person.comment.trim()}';
    final ideas = withGifts
        ? person.gifts.where((g) => !g.given).map((g) => g.title)
        : const <String>[];
    final giftNote =
        ideas.isEmpty ? '' : '\n💡 Идеи подарков: ${ideas.join(', ')}';
    final jubilee = age != null && isJubilee(age);
    final occasion = jubilee ? 'юбилей' : 'день рождения';
    // «поздравить его/её», «подготовить ему/ей подарок»; без пола — без местоимения.
    final (him, toHim) = switch (person.gender) {
      Gender.male => (' его', ' ему'),
      Gender.female => (' её', ' ей'),
      null => ('', ''),
    };

    // Склонённое имя или null — тогда фраза строится с именем
    // в именительном: «день рождения — Алексей» вместо «у Алексей».
    final gen = person.genitiveName;
    final dat = person.dativeName;
    final ageStr = age != null ? '$age ${yearsWord(age)}' : '';

    if (kind == EventKind.warning) {
      final days = daysBetween(at, birthday);
      final when = days <= 1 ? 'Завтра' : 'Через $days ${daysWord(days)}';
      final String what;
      if (age != null) {
        what = dat != null
            ? '$dat исполнится $ageStr${jubilee ? ' — юбилей!' : ''}'
            : '$occasion — $name, исполнится $ageStr';
      } else {
        what = gen != null ? '$occasion у $gen' : '$occasion — $name';
      }
      return (
        title: '🎁 Скоро $occasion: $name',
        body: '$when ($dateStr) $what. '
            'Не забудьте подготовить$toHim подарок!$giftNote$note',
      );
    }

    final late = daysBetween(birthday, at);
    if (late <= 0) {
      final String what;
      if (age != null) {
        what = dat != null
            ? '$dat исполняется $ageStr.'
            : '$name — сегодня исполняется $ageStr.';
      } else {
        what = gen != null
            ? 'Сегодня день рождения у $gen.'
            : 'Сегодня день рождения: $name.';
      }
      return (
        title: jubilee ? '🎖 Сегодня юбилей!' : '🎉 Сегодня день рождения!',
        body: '$what Не забудьте поздравить$him!$note',
      );
    }
    final who = gen != null ? 'у $gen' : '— $name';
    final turned = age == null
        ? ''
        : gen != null
            ? ' — исполнилось $ageStr'
            : ', исполнилось $ageStr';
    return (
      title: '🎉 Пропущенный $occasion',
      body: '$dateStr был $occasion $who$turned. '
          'Ещё не поздно поздравить$him!$note',
    );
  }
}

/// Все события вокруг [now]: недавние (для «догоняющих» уведомлений)
/// и будущие примерно на год вперёд. Отсортированы по времени показа.
List<BirthdayEvent> buildEvents(List<Person> people, DateTime now,
    [AppSettings settings = const AppSettings()]) {
  final h = settings.notifyHour, m = settings.notifyMinute;
  final withComment = settings.useComments;
  final horizon = now.add(const Duration(days: 400));
  final result = <BirthdayEvent>[];

  void add(BirthdayEvent e) {
    final past = !e.fireAt.isAfter(now);
    if ((past && e.isRelevant(now)) || (!past && e.fireAt.isBefore(horizon))) {
      result.add(e);
    }
  }

  for (final p in people) {
    for (var y = now.year - 1; y <= now.year + 1; y++) {
      if (p.year != null && y <= p.year!) continue;
      final bd = occurrenceIn(y, p.month, p.day);
      add(BirthdayEvent(
          p, EventKind.birthday, bd, DateTime(bd.year, bd.month, bd.day, h, m),
          withComment: withComment));
      if (settings.useAdvance && p.daysBefore > 0) {
        add(BirthdayEvent(p, EventKind.warning, bd,
            DateTime(bd.year, bd.month, bd.day - p.daysBefore, h, m),
            withComment: withComment, withGifts: settings.useGifts));
      }
    }
  }
  result.sort((a, b) => a.fireAt.compareTo(b.fireAt));
  return result;
}
