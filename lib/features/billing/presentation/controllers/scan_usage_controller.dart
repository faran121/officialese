import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../services/remote_config/remote_config_service.dart';
import '../../domain/entities/scan_usage.dart';
import '../../domain/entities/subscription_tier.dart';
import '../../domain/usecases/consume_scan.dart';

final scanUsageControllerProvider =
    AsyncNotifierProvider<ScanUsageController, int>(ScanUsageController.new);

/// Owns the current month's scan count. Free-tier enforcement lives here as
/// a single `requestScan` gate the UI calls before starting any scan — the
/// understanding core itself (AnalyzeLetter) is never touched, so existing
/// analysis behavior is unaffected by billing status.
class ScanUsageController extends AsyncNotifier<int> {
  static const _consumeScan = ConsumeScan();

  @override
  Future<int> build() async {
    final usage = await ref
        .read(scanUsageRepositoryProvider)
        .loadFor(DateTime.now());
    return usage.count;
  }

  /// The free-tier monthly cap. Remote-config-tunable (e.g. widened for a
  /// promotion) without an app release; falls back to the built-in default
  /// on any remote config failure.
  int get _freeMonthlyLimit => ref
      .read(remoteConfigServiceProvider)
      .getInt(
        RemoteConfigKeys.freeMonthlyScanLimit,
        defaultValue: AppConstants.freeMonthlyScanLimit,
      );

  /// Free scans left this month, or null for Pro (unlimited — never shown
  /// as a countdown).
  int? remainingFreeScans({required bool isPro}) {
    if (isPro) return null;
    final used = state.value ?? 0;
    final remaining = _freeMonthlyLimit - used;
    return remaining < 0 ? 0 : remaining;
  }

  /// Attempts to consume one scan slot. Returns true when the scan may
  /// proceed; false means the free monthly limit is reached and the caller
  /// must show the paywall instead of scanning. A denial never touches the
  /// stored count — mirrors the server's rollback-on-deny behavior.
  Future<bool> requestScan({required bool isPro}) async {
    final current = state.value ?? 0;
    final result = _consumeScan(
      tier: isPro ? SubscriptionTier.pro : SubscriptionTier.free,
      currentCount: current,
      freeMonthlyLimit: _freeMonthlyLimit,
    );
    if (result.allowed) {
      state = AsyncValue.data(result.newCount);
      await ref
          .read(scanUsageRepositoryProvider)
          .save(ScanUsage(month: DateTime.now(), count: result.newCount));
    }
    return result.allowed;
  }
}
