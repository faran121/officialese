import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';

/// Purchase/restore action state for the paywall — separate from the
/// entitlement stream itself (`isProProvider`), which is the source of
/// truth for "is the user Pro". This controller only tracks the in-flight
/// request so the paywall can show a spinner and surface a failure.
final paywallControllerProvider =
    NotifierProvider<PaywallController, AsyncValue<void>?>(
      PaywallController.new,
    );

class PaywallController extends Notifier<AsyncValue<void>?> {
  @override
  AsyncValue<void>? build() => null;

  Future<void> purchase(String packageId) async {
    state = const AsyncValue.loading();
    try {
      final result = await ref.read(billingServiceProvider).purchase(packageId);
      if (result == null) {
        state = null; // cancelled — no error, just back to idle
        return;
      }
      state = const AsyncValue.data(null);
      await ref
          .read(analyticsServiceProvider)
          .logEvent(
            'purchase_completed',
            parameters: {'package_id': packageId},
          );
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> restore() async {
    state = const AsyncValue.loading();
    try {
      await ref.read(billingServiceProvider).restorePurchases();
      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }
}
