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
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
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
