/// Minimal date/time formatting (avoids pulling in `intl` for two formats).
abstract final class TimeFormat {
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// `14:05:09`
  static String time(DateTime value) =>
      '${_two(value.hour)}:${_two(value.minute)}:${_two(value.second)}';

  /// `30 Nov 2026`
  static String date(DateTime value) =>
      '${value.day} ${_months[value.month - 1]} ${value.year}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}
