import 'package:intl/intl.dart';

String formatDate(DateTime date) => DateFormat('MMM d, y').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('MMM d, y • h:mm a').format(date);

String formatTime(DateTime date) => DateFormat('h:mm a').format(date);

String formatApiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

String formatApiDateTime(DateTime date) {
  final day = DateFormat('yyyy-MM-dd').format(date);
  final time = DateFormat('HH:mm:ss').format(date);
  return '${day}T$time';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
