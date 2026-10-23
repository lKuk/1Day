/// Час уведомлений по умолчанию (меняется в настройках).
const int kDefaultNotifyHour = 7;

String formatTime(int hour, int minute) =>
    '$hour:${minute.toString().padLeft(2, '0')}';

const monthsGenitive = [
  'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
  'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
];

const monthsNominative = [
  'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
  'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool isLeapYear(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

/// Количество дней в месяце. Без года февраль считается 29-дневным.
int daysInMonth(int month, [int? year]) {
  if (month == 2) return (year == null || isLeapYear(year)) ? 29 : 28;
  return const [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1];
}

/// Дата празднования в конкретном году (29.02 в невисокосный год → 28.02).
DateTime occurrenceIn(int year, int month, int day) {
  if (month == 2 && day == 29 && !isLeapYear(year)) return DateTime(year, 2, 28);
  return DateTime(year, month, day);
}

/// Ближайший день рождения начиная с сегодняшнего дня (включительно).
DateTime nextOccurrence(int month, int day, DateTime from) {
  final today = dateOnly(from);
  var d = occurrenceIn(today.year, month, day);
  if (d.isBefore(today)) d = occurrenceIn(today.year + 1, month, day);
  return d;
}

/// Разница в календарных днях (без влияния перехода на летнее время).
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

/// Полных лет на дату [date]; null, если год рождения неизвестен.
int? ageOn(int? birthYear, int month, int day, DateTime date) {
  if (birthYear == null) return null;
  var age = date.year - birthYear;
  if (dateOnly(date).isBefore(occurrenceIn(date.year, month, day))) age--;
  return age;
}

String plural(int n, String one, String few, String many) {
  final n100 = n.abs() % 100;
  final n10 = n100 % 10;
  if (n100 >= 11 && n100 <= 14) return many;
  if (n10 == 1) return one;
  if (n10 >= 2 && n10 <= 4) return few;
  return many;
}

/// Юбилей — каждые 5 лет: 5, 10, … 25, 30, … 50.
bool isJubilee(int age) => age > 0 && age % 5 == 0;

const _zodiac = [
  '♑ Козерог', '♒ Водолей', '♓ Рыбы', '♈ Овен', '♉ Телец', '♊ Близнецы',
  '♋ Рак', '♌ Лев', '♍ Дева', '♎ Весы', '♏ Скорпион', '♐ Стрелец',
];

/// Последний день месяца, до которого действует «ранний» знак месяца
/// (январь — Козерог до 19-го, затем Водолей и т.д.).
const _zodiacCutoff = [19, 18, 20, 19, 20, 20, 22, 22, 22, 22, 21, 21];

/// Знак зодиака с символом, например «♌ Лев».
String zodiacSign(int day, int month) => day <= _zodiacCutoff[month - 1]
    ? _zodiac[month - 1]
    : _zodiac[month % 12];

/// Знак зодиака по частям: символ и название.
({String symbol, String name}) zodiacParts(int day, int month) {
  final s = zodiacSign(day, month);
  final i = s.indexOf(' ');
  return (symbol: s.substring(0, i), name: s.substring(i + 1));
}

String yearsWord(int n) => plural(n, 'год', 'года', 'лет');

String daysWord(int n) => plural(n, 'день', 'дня', 'дней');

String formatDayMonth(int day, int month) => '$day ${monthsGenitive[month - 1]}';
