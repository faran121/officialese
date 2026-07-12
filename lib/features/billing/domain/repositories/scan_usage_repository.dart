import '../entities/scan_usage.dart';

/// Persistence boundary for the current month's scan count.
abstract interface class ScanUsageRepository {
  Future<ScanUsage> loadFor(DateTime month);
  Future<void> save(ScanUsage usage);
}
