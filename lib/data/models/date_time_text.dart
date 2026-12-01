import '../../core/error/exceptions.dart';

/// Converts the human-readable dates and hours sent by the API
/// ("22 October, 2023", "Sun 4", "10.00 AM") into Dart values.
abstract final class DateTimeText {
  static const _months = [
    'january',
    'february',
    'march',
    'april',
    'may',
    'june',
    'july',
    'august',
    'september',
    'october',
    'november',
    'december',
  ];

  static const _weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  static final _longDate = RegExp(r'^(\d{1,2})\s+([A-Za-z]+),?\s+(\d{4})$');
  static final _dayLabel = RegExp(r'^([A-Za-z]{3})[A-Za-z]*\.?\s+(\d{1,2})$');
  static final _clock = RegExp(
    r'^(\d{1,2})[.:](\d{2})\s*([AP]M)$',
    caseSensitive: false,
  );

  /// "22 October, 2023" -> DateTime(2023, 10, 22).
  static DateTime parseLongDate(String text) {
    final match = _longDate.firstMatch(text.trim());
    // Full month name or its first three letters ("October" / "Oct").
    final word = match?.group(2)!.toLowerCase() ?? '';
    final month = _months.indexWhere(
      (m) => word == m || (word.length == 3 && m.startsWith(word)),
    );
    if (match == null || month < 0) {
      throw ParsingException('Invalid date "$text"');
    }
    final date = DateTime(
      int.parse(match.group(3)!),
      month + 1,
      int.parse(match.group(1)!),
    );
    if (date.day != int.parse(match.group(1)!)) {
      throw ParsingException('Invalid date "$text"');
    }
    return date;
  }

  /// "08:00 AM - 10.30 AM" -> ("08:00 AM", "10.30 AM").
  static (String, String) splitTimeRange(String text) {
    final parts = text.split(' - ');
    return parts.length == 2
        ? (parts[0].trim(), parts[1].trim())
        : (text.trim(), '');
  }

  /// The booking screen shows days as "Sun 4" (weekday + day of month).
  /// Returns the first date from [today] on that matches both; if the
  /// weekday is unknown, the first date with that day of month.
  static DateTime resolveDayLabel(String label, DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    final match = _dayLabel.firstMatch(label.trim());
    if (match == null) {
      throw ParsingException('Invalid day "$label"');
    }
    final weekday = _weekdays.indexOf(match.group(1)!.toLowerCase()) + 1;
    final day = int.parse(match.group(2)!);
    if (day < 1 || day > 31) throw ParsingException('Invalid day "$label"');

    DateTime? firstWithDay;
    // A (weekday, day of month) pair repeats at least every few years.
    for (var i = 0; i < 12 * 12; i++) {
      final candidate = DateTime(start.year, start.month + i, day);
      if (candidate.day != day || candidate.isBefore(start)) continue;
      firstWithDay ??= candidate;
      if (weekday == 0 || candidate.weekday == weekday) return candidate;
    }
    return firstWithDay ?? start;
  }

  /// "10.00 AM" + 30 min -> "10.30 AM" (same separator as the input).
  /// Returns an empty string when [label] is not a clock time.
  static String addMinutes(String label, int minutes) {
    final match = _clock.firstMatch(label.trim());
    if (match == null) return '';
    final separator = label.contains(':') ? ':' : '.';
    final hour12 = int.parse(match.group(1)!) % 12;
    final isPm = match.group(3)!.toUpperCase() == 'PM';
    final total =
        ((hour12 + (isPm ? 12 : 0)) * 60 +
            int.parse(match.group(2)!) +
            minutes) %
        (24 * 60);
    final h24 = total ~/ 60;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '${h12.toString().padLeft(2, '0')}$separator'
        '${(total % 60).toString().padLeft(2, '0')} ${h24 < 12 ? 'AM' : 'PM'}';
  }

  /// DateTime(2027, 4, 4) -> "2027-04-04".
  static String isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
