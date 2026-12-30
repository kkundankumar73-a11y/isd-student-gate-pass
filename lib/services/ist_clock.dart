/// Asia/Kolkata (IST, UTC+05:30) clock and date/time helpers.
/// Always produces IST timestamps regardless of device local timezone.
class IstClock {
  static const Duration istOffset = Duration(hours: 5, minutes: 30);

  DateTime Function()? _overrideNow;

  IstClock([this._overrideNow]);

  /// Returns current wall-clock DateTime in IST (stored in UTC representation
  /// where year/month/day/hour/minute/second reflect Asia/Kolkata time).
  DateTime nowIst() {
    if (_overrideNow != null) {
      return _overrideNow!();
    }
    return DateTime.now().toUtc().add(istOffset);
  }

  void setTestClock(DateTime Function()? fn) {
    _overrideNow = fn;
  }

  static DateTime parseIst(String iso) {
    // Stored ISO strings represent IST local components (YYYY-MM-DDTHH:mm:ss).
    return DateTime.parse(iso);
  }

  static String toIsoIst(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y-$m-${d}T$hh:$mm:$ss';
  }

  static String dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  static String formatTime(DateTime dt) {
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final mm = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${h12.toString().padLeft(2, '0')}:$mm $ampm IST';
  }

  static String formatDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final dt = parseIst(iso);
    return '${formatDate(dt)}, ${formatTime(dt)}';
  }

  static String formatDurationOutside(String checkoutIso, String? checkinIso, DateTime nowIst) {
    final start = parseIst(checkoutIso);
    final end = (checkinIso != null && checkinIso.isNotEmpty)
        ? parseIst(checkinIso)
        : nowIst;
    final diff = end.difference(start);
    if (diff.isNegative) return '0m';
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    if (hours > 0) return '${hours}h ${mins}m';
    return '${mins}m';
  }
}
