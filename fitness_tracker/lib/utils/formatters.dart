import 'package:intl/intl.dart';

final _dateFormat = DateFormat('EEE, d MMM yyyy');
final _shortDate = DateFormat('d MMM');

String formatDate(DateTime date) => _dateFormat.format(date);
String formatShortDate(DateTime date) => _shortDate.format(date);

/// 75 -> "1h 15m", 40 -> "40m".
String formatDuration(int minutes) {
  if (minutes < 60) return '${minutes}m';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// 12.0 -> "12", 12.5 -> "12.5".
String formatNumber(num value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 1 -> "1 exercise", 3 -> "3 exercises".
String plural(int count, String word) => '$count $word${count == 1 ? '' : 's'}';
