import 'package:intl/intl.dart';

class DateFormatter {
  static String formatMatchTime(DateTime? dateTime) {
    if (dateTime == null) return 'TBD';
    return DateFormat('EEE, d MMM • h:mm a').format(dateTime.toLocal());
  }

  static String formatShortTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    return DateFormat('h:mm a').format(dateTime.toLocal());
  }

  static String formatUpdatedAt(DateTime? dateTime) {
    if (dateTime == null) return '';
    final difference = DateTime.now().difference(dateTime);
    if (difference.inSeconds < 60) {
      return 'Fetched just now';
    } else if (difference.inMinutes < 60) {
      return 'Fetched ${difference.inMinutes}m ago';
    } else {
      return 'Fetched ${DateFormat('d MMM, h:mm a').format(dateTime.toLocal())}';
    }
  }
}
