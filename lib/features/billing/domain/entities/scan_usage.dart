/// Tracks how many scans a user has consumed in one calendar month. Mirrors
/// the `scan_usage` table + `consume_scan` function used once a real backend
/// is wired up, so the free-tier limit behaves identically offline.
class ScanUsage {
  const ScanUsage({required this.month, required this.count});

  /// The first day of the month this count applies to (local time), so a
  /// month boundary is a plain date comparison.
  final DateTime month;
  final int count;

  static DateTime monthKeyFor(DateTime date) => DateTime(date.year, date.month);
}
