import 'dart:convert';

import '../models/person.dart';
import '../models/settings.dart';
import '../utils/dates.dart';

enum EventKind { warning, birthday }

/// Стабильный id уведомления из строкового ключа (FNV-1a, 31 бит).
int notificationIdFor(String key) {
  var h = 0x811c9dc5;
  for (final c in utf8.encode(key)) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

/// Одно конкретное уведомление: предупреждение или уведомление в сам день
/// для определённой записи (дня рождения, годовщины, праздника, события)
/// определённого года.
class BirthdayEvent {
  final Person person;
  final EventKind kind;

  /// Дата события (без времени).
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
        birthday.day + person.kind.graceDays + 1);
    return now.isBefore(end);
  }

  /// Заголовок и текст уведомления с точки зрения даты [at].
  ({String title, String body}) texts(DateTime at) => switch (person.kind) {
        EntryKind.birthday => _birthdayTexts(at),
        EntryKind.anniversary => _anniversaryTexts(at),
        EntryKind.holiday => _holidayTexts(at),
        EntryKind.event => _eventTexts(at),
      };

  String get _dateStr => formatDayMonth(birthday.day, birthday.month);

  String get _note => !withComment || person.comment.trim().isEmpty
      ? ''
      : '\n📝 ${person.comment.trim()}';

  String get _giftNote {
    final ideas = withGifts && person.kind.hasGifts
        ? person.gifts.where((g) => !g.given).map((g) => g.title)
        : const <String>[];
    return ideas.isEmpty ? '' : '\n💡 Идеи подарков: ${ideas.join(', ')}';
  }

  /// «Завтра» / «Через 3 дня» — для предупреждения.
  String _when(DateTime at) {
    final days = daysBetween(at, birthday);
    return days <= 1 ? 'Завтра' : 'Через $days ${daysWord(days)}';
  }

  ({String title, String body}) _anniversaryTexts(DateTime at) {
    final name = person.name;
    final n = person.year == null ? null : birthday.year - person.year!;
    final jubilee = n != null && isJubilee(n);
    final count = n == null ? '' : ', $n ${yearsWord(n)}';
    final mark = jubilee ? ' — юбилей!' : '';
    if (kind == EventKind.warning) {
      return (
        title: '💍 Скоро годовщина: $name',
        body: '${_when(at)} ($_dateStr) — $name$count$mark$_giftNote$_note',
      );
    }
    if (daysBetween(birthday, at) <= 0) {
      return (
        title: jubilee ? '🎖 Сегодня юбилей!' : '💍 Сегодня годовщина!',
        body: '$name$count.$_note',
      );
    }
    return (
      title: '💍 Пропущенная годовщина',
      body: '$_dateStr была годовщина: $name$count.$_note',
    );
  }

  ({String title, String body}) _holidayTexts(DateTime at) {
    final name = person.name;
    if (kind == EventKind.warning) {
      return (
        title: '🎊 Скоро праздник: $name',
        body: '${_when(at)} ($_dateStr) — $name. '
            'Не забудьте подготовить поздравления!$_giftNote$_note',
      );
    }
    if (daysBetween(birthday, at) <= 0) {
      return (
        title: '🎊 Сегодня праздник!',
        body: '$name. Не забудьте поздравить!$_note',
      );
    }
    return (
      title: '🎊 Пропущенный праздник',
      body: '$_dateStr был праздник: $name.$_note',
    );
  }

  ({String title, String body}) _eventTexts(DateTime at) {
    final name = person.name;
    if (kind == EventKind.warning) {
      return (
        title: '📌 Скоро: $name',
        body: '${_when(at)} ($_dateStr) — $name.$_note',
      );
    }
    if (daysBetween(birthday, at) <= 0) {
      return (title: '📌 Сегодня: $name', body: 'Не забудьте: $name.$_note');
    }
    return (
      title: '📌 Пропущенное событие',
      body: '$_dateStr — $name. Ещё не поздно!$_note',
    );
  }

  ({String title, String body}) _birthdayTexts(DateTime at) {
    final name = person.name;
    final age = person.year == null ? null : birthday.year - person.year!;
    final dateStr = _dateStr;
    final note = _note;
    final giftNote = _giftNote;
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
      final when = _when(at);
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
