import 'package:intl/intl.dart';

class Helpers {
  Helpers._();

  // Indian/Nepali digit grouping: 1,00,000.
  static final NumberFormat _nprFormat = NumberFormat.decimalPattern('en_IN');

  /// Formats an amount as NPR currency, e.g. "NPR 5,500".
  static String formatNpr(num amount) => 'NPR ${_nprFormat.format(amount)}';

  static String formatDate(DateTime? date) =>
      date == null ? '-' : DateFormat('d MMM yyyy').format(date);

  static String formatDateTime(DateTime? date) =>
      date == null ? '-' : DateFormat('d MMM yyyy, h:mm a').format(date);

  /// Date in the ISO form used for stored form values: 2001-04-27.
  static String isoDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
