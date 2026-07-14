import 'package:intl/intl.dart';

/// Date helpers shared across screens, budgets and reports.
class AppDateUtils {
  AppDateUtils._();

  static final DateFormat dayFormat = DateFormat('EEE, d MMM yyyy');
  static final DateFormat shortDayFormat = DateFormat('d MMM');
  static final DateFormat monthFormat = DateFormat('MMMM yyyy');
  static final DateFormat shortMonthFormat = DateFormat('MMM');
  static final DateFormat timeFormat = DateFormat('HH:mm');
  static final DateFormat fullFormat = DateFormat('d MMM yyyy, HH:mm');

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  /// Monday-based start of week.
  static DateTime startOfWeek(DateTime d) =>
      startOfDay(d).subtract(Duration(days: d.weekday - 1));

  static DateTime endOfWeek(DateTime d) =>
      endOfDay(startOfWeek(d).add(const Duration(days: 6)));

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  static DateTime endOfMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 0, 23, 59, 59, 999);

  static DateTime startOfYear(DateTime d) => DateTime(d.year);

  static DateTime endOfYear(DateTime d) =>
      DateTime(d.year, 12, 31, 23, 59, 59, 999);

  static int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

  /// Human friendly label: Today, Yesterday, or a formatted date.
  static String relativeDayLabel(DateTime date) {
    final now = DateTime.now();
    if (isSameDay(date, now)) return 'Today';
    if (isSameDay(date, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    return dayFormat.format(date);
  }
}
