import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/scan_usage.dart';
import '../../domain/repositories/scan_usage_repository.dart';

/// In-memory implementation, the provider's own default (mock-first wiring).
class InMemoryScanUsageRepository implements ScanUsageRepository {
  final _byMonth = <DateTime, int>{};

  @override
  Future<ScanUsage> loadFor(DateTime month) async {
    final key = ScanUsage.monthKeyFor(month);
    return ScanUsage(month: key, count: _byMonth[key] ?? 0);
  }

  @override
  Future<void> save(ScanUsage usage) async {
    _byMonth[ScanUsage.monthKeyFor(usage.month)] = usage.count;
  }
}

/// SharedPreferences-backed implementation, overridden in at app startup.
/// Only ever stores the current month's key — old months are simply
/// overwritten, never accumulated, since only the current month is ever
/// queried.
class SharedPreferencesScanUsageRepository implements ScanUsageRepository {
  SharedPreferencesScanUsageRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _keyMonth = 'scan_usage.month';
  static const _keyCount = 'scan_usage.count';

  @override
  Future<ScanUsage> loadFor(DateTime month) async {
    final key = ScanUsage.monthKeyFor(month);
    final storedMonthIso = _prefs.getString(_keyMonth);
    if (storedMonthIso == null) return ScanUsage(month: key, count: 0);

    final storedMonth = DateTime.tryParse(storedMonthIso);
    if (storedMonth == null || storedMonth != key) {
      // A new calendar month always starts at zero — the cap never carries
      // over and never applies retroactively to a prior month's count.
      return ScanUsage(month: key, count: 0);
    }
    return ScanUsage(month: key, count: _prefs.getInt(_keyCount) ?? 0);
  }

  @override
  Future<void> save(ScanUsage usage) async {
    await _prefs.setString(
      _keyMonth,
      ScanUsage.monthKeyFor(usage.month).toIso8601String(),
    );
    await _prefs.setInt(_keyCount, usage.count);
  }
}
