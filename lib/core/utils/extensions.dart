import 'package:intl/intl.dart';

extension DateTimeFormatting on DateTime {
  String formatShort() => DateFormat('dd MMM yyyy, HH:mm').format(this);
}
