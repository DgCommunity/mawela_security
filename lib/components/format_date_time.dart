import 'package:intl/intl.dart';

class FormatDateTime {

  String formatDateTime(String? isoDate, String? time) {
    try {
      final date = isoDate != null && isoDate.isNotEmpty
          ? DateTime.parse(isoDate)
          : DateTime.now();

      if (time != null && time.isNotEmpty) {
        final timeFormat = DateFormat('HH:mm');
        final parsedTime = timeFormat.parse(time);
        final hours = parsedTime.hour;
        final minutes = parsedTime.minute;

        final dateTime =
        DateTime(date.year, date.month, date.day, hours, minutes);
        return DateFormat('d MMMM yyyy \'at\' HH:mm').format(dateTime);
      }

      return DateFormat('d MMMM yyyy').format(date);
    } catch (e) {
      return DateFormat('d MMMM yyyy \'at\' HH:mm').format(DateTime.now());
    }
  }
}