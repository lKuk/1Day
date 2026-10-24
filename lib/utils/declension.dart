import '../models/person.dart';
import 'petrovich_rules.dart';

/// Падежи, которые нужны в текстах уведомлений.
enum NameCase {
  /// Родительный: «день рождения у Алексея».
  genitive,

  /// Дательный: «Алексею исполнится 35 лет».
  dative,
}

enum _Part { first, last, middle }

/// Склоняет «ФИО» в [nameCase]. Возвращает null, если уверенно просклонять
/// нельзя — тогда текст строится так, чтобы имя осталось в именительном.
///
/// Принцип: неправильное склонение хуже, чем никакого. Поэтому null, если:
/// — нет кириллических слов или их больше трёх;
/// — непонятно, какое слово фамилия;
/// — пол не указан, а склонение от него зависит («Игорь» → ?).
///
/// Хвост после имени (скобки, эмодзи, латиница) остаётся как есть:
/// «Коля (работа)» → «Коли (работа)».
String? declineName(String fullName, Gender? gender, NameCase nameCase) {
  final m = RegExp(
          r'^\s*([А-Яа-яЁё]+(?:-[А-Яа-яЁё]+)*(?:\s+[А-Яа-яЁё]+(?:-[А-Яа-яЁё]+)*)*)(.*)$',
          dotAll: true)
      .firstMatch(fullName);
  if (m == null) return null;
  final words = m.group(1)!.split(RegExp(r'\s+'));
  final tail = m.group(2)!;
  if (words.length > 3) return null;

  final parts = _classify(words);
  if (parts == null) return null;

  // Пол: указанный пользователем, иначе по отчеству.
  String? g = switch (gender) {
    Gender.male => 'male',
    Gender.female => 'female',
    null => null,
  };
  for (var i = 0; i < words.length && g == null; i++) {
    if (parts[i] == _Part.middle) g = _patronymicGender(words[i]);
  }

  String? decline(String g) {
    final result = <String>[];
    for (var i = 0; i < words.length; i++) {
      final w = _declineCompound(words[i], parts[i], g, nameCase);
      if (w == null) return null;
      result.add(w);
    }
    return result.join(' ') + tail;
  }

  if (g != null) return decline(g);
  // Пол неизвестен: склоняем и как мужское, и как женское. Совпало
  // («Маша» → «Маши») — значит, от пола не зависит; иначе («Алексей») — null.
  final asMale = decline('male');
  return asMale != null && asMale == decline('female') ? asMale : null;
}

/// Определяет роль каждого слова. null — если порядок непонятен.
List<_Part>? _classify(List<String> words) {
  final isMiddle = words.map((w) => _patronymicGender(w) != null).toList();
  switch (words.length) {
    case 1:
      return [_Part.first];
    case 2:
      if (isMiddle[1]) return [_Part.first, _Part.middle];
      if (isMiddle[0]) return null;
      final known = words.map(_isKnownFirstName).toList();
      if (known[0] && !known[1]) return [_Part.first, _Part.last];
      if (known[1] && !known[0]) return [_Part.last, _Part.first];
      final surname = words.map(_looksLikeSurname).toList();
      if (surname[1] && !surname[0]) return [_Part.first, _Part.last];
      if (surname[0] && !surname[1]) return [_Part.last, _Part.first];
      // «Бабушка Нина», «Мама Люда», «Саша Маша» — обе части как имена.
      if (!surname[0] && !surname[1]) return [_Part.first, _Part.first];
      return null;
    case 3:
      if (isMiddle[2] && !isMiddle[1]) {
        return [_Part.last, _Part.first, _Part.middle]; // Иванов Алексей Иванович
      }
      if (isMiddle[1] && !isMiddle[2]) {
        return [_Part.first, _Part.middle, _Part.last]; // Алексей Иванович Иванов
      }
      return null;
  }
  return null;
}

String? _patronymicGender(String word) {
  final w = word.toLowerCase();
  if (RegExp(r'(ович|евич|ьич|ич)$').hasMatch(w) && w.length > 4) return 'male';
  if (RegExp(r'(овна|евна|ична|инична)$').hasMatch(w)) return 'female';
  return null;
}

bool _looksLikeSurname(String word) =>
    RegExp(r'(ов|ев|ёв|ова|ева|ёва|ин|ын|ына|ский|цкий|ская|цкая|ской|цкой|'
            r'ых|их|енко|ук|юк|чук|ян|янц|дзе|швили)$')
        .hasMatch(word.toLowerCase());

bool _isKnownFirstName(String word) =>
    _firstNames.contains(word.toLowerCase().replaceAll('ё', 'е'));

/// Склоняет слово, в том числе двойное через дефис (Анна-Мария, Римский-Корсаков).
String? _declineCompound(String word, _Part part, String g, NameCase c) {
  final pieces = word.split('-');
  final out = <String>[];
  for (var i = 0; i < pieces.length; i++) {
    final tags =
        pieces.length > 1 && i == 0 ? const ['first_word'] : const <String>[];
    final d = _declineWord(pieces[i], part, g, c, tags);
    if (d == null) return null;
    out.add(d);
  }
  return out.join('-');
}

String? _declineWord(
    String word, _Part part, String g, NameCase c, List<String> tags) {
  final set = switch (part) {
    _Part.first => petrovichFirstname,
    _Part.last => petrovichLastname,
    _Part.middle => petrovichMiddlename,
  };
  final lower = word.toLowerCase();
  final rule = _findRule(set.exceptions, lower, g, tags, wholeWord: true) ??
      _findRule(set.suffixes, lower, g, tags, wholeWord: false);
  if (rule == null) return null;
  return _apply(word, rule.mods[c.index]);
}

/// Как в petrovich: первое подходящее правило; правило с полом применяется,
/// только если пол совпадает.
PetrovichRule? _findRule(
    List<PetrovichRule> rules, String word, String g, List<String> tags,
    {required bool wholeWord}) {
  for (final r in rules) {
    if (r.gender != 'androgynous' && r.gender != g) continue;
    if (!r.tags.every(tags.contains)) continue;
    for (final t in r.test) {
      if (wholeWord ? word == t : word.endsWith(t)) return r;
    }
  }
  return null;
}

/// Модификатор petrovich: «.» — без изменений, каждый «-» отрезает букву,
/// остальное дописывается.
String _apply(String word, String mod) {
  if (mod == '.') return word;
  var cut = 0;
  while (cut < mod.length && mod[cut] == '-') {
    cut++;
  }
  if (cut > word.length) return word;
  var suffix = mod.substring(cut);
  final upper = word.length > 1 && word == word.toUpperCase();
  if (upper) suffix = suffix.toUpperCase();
  return word.substring(0, word.length - cut) + suffix;
}

/// Частые имена (в т.ч. краткие формы) — помогают понять, где имя, а где
/// фамилия, когда слов два: «Петров Алексей», «Алексей Петров». «ё» → «е».
const _firstNames = {
  // мужские
  'александр', 'алексей', 'анатолий', 'андрей', 'антон', 'аркадий', 'арсений',
  'артем', 'артур', 'богдан', 'борис', 'вадим', 'валентин', 'валерий',
  'василий', 'виктор', 'виталий', 'владимир', 'владислав', 'вячеслав',
  'геннадий', 'георгий', 'герман', 'глеб', 'григорий', 'даниил', 'денис',
  'дмитрий', 'евгений', 'егор', 'захар', 'иван', 'игорь', 'илья', 'кирилл',
  'константин', 'лев', 'леонид', 'макар', 'максим', 'марк', 'матвей',
  'михаил', 'никита', 'николай', 'олег', 'павел', 'петр', 'роман', 'руслан',
  'семен', 'сергей', 'станислав', 'степан', 'тимофей', 'тимур', 'федор',
  'филипп', 'юрий', 'ярослав', 'эдуард', 'платон', 'савелий', 'всеволод',
  // женские
  'александра', 'алена', 'алина', 'алиса', 'алла', 'анастасия', 'ангелина',
  'анна', 'антонина', 'арина', 'валентина', 'валерия', 'вера', 'вероника',
  'виктория', 'галина', 'дарья', 'диана', 'ева', 'евгения', 'екатерина',
  'елена', 'елизавета', 'жанна', 'зинаида', 'зоя', 'инна', 'ирина', 'карина',
  'кира', 'кристина', 'ксения', 'лариса', 'лидия', 'любовь', 'людмила',
  'маргарита', 'марина', 'мария', 'милана', 'надежда', 'наталья', 'наталия',
  'нина', 'оксана', 'ольга', 'полина', 'раиса', 'светлана', 'софия', 'софья',
  'тамара', 'татьяна', 'ульяна', 'юлия', 'яна', 'василиса', 'варвара',
  'злата', 'лилия', 'майя', 'нелли', 'регина', 'снежана', 'эльвира',
  // краткие
  'саша', 'шура', 'леша', 'андрюша', 'вася', 'витя', 'вова', 'володя',
  'гена', 'гоша', 'гриша', 'дима', 'женя', 'ваня', 'игорек', 'кирюша',
  'костя', 'коля', 'леня', 'миша', 'никитка', 'паша', 'петя', 'рома', 'сережа',
  'слава', 'степа', 'толя', 'федя', 'юра', 'ярик', 'аня', 'настя', 'валя',
  'варя', 'даша', 'катя', 'лена', 'лиза', 'люба', 'люда', 'маша', 'надя',
  'наташа', 'оля', 'поля', 'света', 'соня', 'таня', 'тома', 'уля', 'юля',
  'галя', 'зина', 'ира', 'ксюша', 'лида', 'рита', 'вика', 'лера', 'тоня',
};
