/// Pure formatting helpers shared across the mobile app.
abstract final class Formatters {
  static const List<String> _months = [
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

  static const List<String> _weekdays = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];

  static const List<String> _fullMonths = [
    'JANUARY',
    'FEBRUARY',
    'MARCH',
    'APRIL',
    'MAY',
    'JUNE',
    'JULY',
    'AUGUST',
    'SEPTEMBER',
    'OCTOBER',
    'NOVEMBER',
    'DECEMBER',
  ];

  static String initials(String name) {
    final bits = name.trim().split(RegExp(r'\s+'));
    final joined = bits
        .take(2)
        .map((s) => s.isEmpty ? '' : s[0].toUpperCase())
        .join();
    return joined.isEmpty ? 'F' : joined;
  }

  static String greeting([DateTime? now]) {
    final h = (now ?? DateTime.now()).hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  static String fullDateUppercase([DateTime? now]) {
    final date = (now ?? DateTime.now()).toLocal();
    final weekday = _weekdays[date.weekday - 1];
    final month = _fullMonths[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  static String normalizeWebsiteUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    if (RegExp(r'^https?://', caseSensitive: false).hasMatch(trimmed)) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  static String extractHost(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return '';
    try {
      return Uri.parse(
        trimmed.startsWith('http') ? trimmed : 'https://$trimmed',
      ).host.replaceFirst('www.', '');
    } catch (_) {
      return trimmed;
    }
  }

  static String displayDate(dynamic value) {
    if (value == null) return 'Recently';
    try {
      final date = DateTime.parse(value.toString()).toLocal();
      final month = _months[date.month - 1];
      return '${date.day} $month ${date.year}';
    } catch (_) {
      return 'Recently';
    }
  }

  static String displayTime(dynamic value) {
    if (value == null) return '';
    try {
      final date = DateTime.parse(value.toString()).toLocal();
      final hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';
      return '$hour12:$minute $period';
    } catch (_) {
      return '';
    }
  }

  static String displayName(String? value, {String fallback = 'Founder'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return fallback;
    return trimmed
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static String titleCase(dynamic value) => (value?.toString() ?? '')
      .replaceAll('_', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  static String humanizeKey(String value) => titleCase(
    value
        .replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) => '${match[1]} ${match[2]}',
        )
        .replaceAll('_', ' '),
  );
}
