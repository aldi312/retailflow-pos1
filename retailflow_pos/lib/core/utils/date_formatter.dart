import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _dateTime = DateFormat('MMM d, yyyy · HH:mm');
  static final DateFormat _dateOnly = DateFormat('MMM d, yyyy');
  static final DateFormat _shortDate = DateFormat('MMM d');
  static final DateFormat _timeOnly = DateFormat('HH:mm');

  static String dateTime(DateTime dt) => _dateTime.format(dt.toLocal());
  static String dateOnly(DateTime dt) => _dateOnly.format(dt.toLocal());
  static String shortDate(DateTime dt) => _shortDate.format(dt.toLocal());
  static String timeOnly(DateTime dt) => _timeOnly.format(dt.toLocal());
}
