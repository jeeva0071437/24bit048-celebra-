/// Compact date formatting helpers for Celebra.
abstract final class AppFormatters {
  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatShortDate(DateTime date) =>
      '${_months[date.month - 1]} ${date.day}';

  static String formatFullDate(DateTime date) =>
      '${_months[date.month - 1]} ${date.day}, ${date.year}';
}
