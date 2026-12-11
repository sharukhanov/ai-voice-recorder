/// Форматирование дат и времени для интерфейса и PDF.
library;

String two(int n) => n.toString().padLeft(2, '0');

/// 75.3 → «01:15»; больше часа → «1:01:15».
String timecode(double seconds) {
  final s = seconds.floor();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
}

/// Длительность для списка: «17 мин», «1 ч 05 мин», «40 с».
String durationLabel(double seconds) {
  final s = seconds.round();
  if (s < 60) return '$s с';
  final m = s ~/ 60;
  if (m < 60) return '$m мин';
  return '${m ~/ 60} ч ${two(m % 60)} мин';
}

/// Длительность целиком, чтобы не путать со временем записи: «1 мин 26 с», «6 мин 52 с», «1 ч 05 мин», «40 с».
String durationLong(double seconds) {
  final s = seconds.round();
  if (s < 60) return '$s с';
  final m = s ~/ 60, sec = s % 60;
  if (m < 60) return sec == 0 ? '$m мин' : '$m мин $sec с';
  return '${m ~/ 60} ч ${two(m % 60)} мин';
}

const _months = [
  'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
  'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
];

/// «Сегодня, 16:17», «Вчера, 09:05», «21 ноября, 16:17», «21 ноября 2025, 16:17».
String dayLabel(DateTime d, {DateTime? now}) {
  now ??= DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final time = '${two(d.hour)}:${two(d.minute)}';
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Сегодня, $time';
  if (diff == 1) return 'Вчера, $time';
  final year = d.year == now.year ? '' : ' ${d.year}';
  return '${d.day} ${_months[d.month - 1]}$year, $time';
}

/// «21.11.2026 16:17»
String fullDate(DateTime d) => '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';

/// Дата из имени файла диктофона: 20261121161707 → 2026-11-21 16:17:07.
DateTime? dateFromRecorderName(String name) {
  final m = RegExp(r'(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})').firstMatch(name);
  if (m == null) return null;
  final p = [for (var i = 1; i <= 6; i++) int.parse(m.group(i)!)];
  return DateTime(p[0], p[1], p[2], p[3], p[4], p[5]);
}
