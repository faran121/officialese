import 'dart:async';

import '../../features/billing/domain/entities/paywall_package.dart';

/// Hides the store SDK (RevenueCat) from the rest of the app. All service
/// failures degrade gracefully — a billing hiccup never crashes the app and
/// never silently grants entitlement.
abstract interface class BillingService {
  Future<void> initialize();

  Future<bool> isSubscribed();

  /// Emits the current entitlement on every change (purchase, restore,
  /// expiry, or a manual refresh). A fresh listener immediately receives the
  /// current value.
  Stream<bool> entitlementChanges();

  Future<List<PaywallPackage>> fetchPackages();

  /// Returns the updated entitlement on success, or null if the purchase
  /// didn't complete (cancelled, failed, or pending).
  Future<bool?> purchase(String packageId);

  Future<bool> restorePurchases();
}

/// Default implementation (mock-first wiring): an in-memory flag broadcast
/// over a real [StreamController], so the app and its tests run fully
/// offline. main.dart overrides to [RevenueCatBillingService] once a real
/// API key is configured.
class MockBillingService implements BillingService {
  final _controller = StreamController<bool>.broadcast();
  var _isSubscribed = false;

  static const _packages = [
    PaywallPackage(
      id: 'pro_monthly',
      title: 'Officialese Pro — Monthly',
      priceLabel: '\$3.99',
      periodLabel: 'per month',
    ),
    PaywallPackage(
      id: 'pro_annual',
      title: 'Officialese Pro — Annual',
      priceLabel: '\$29.00',
      periodLabel: 'per year',
    ),
  ];

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> isSubscribed() async => _isSubscribed;

  @override
  Stream<bool> entitlementChanges() async* {
    // Broadcast streams never replay past events, so a listener that
    // subscribes after a change would otherwise see nothing until the next
    // one. Replay the current value first, then forward live updates.
    yield _isSubscribed;
    yield* _controller.stream;
  }

  @override
  Future<List<PaywallPackage>> fetchPackages() async => _packages;

  @override
  Future<bool?> purchase(String packageId) async {
    _isSubscribed = true;
    _controller.add(_isSubscribed);
    return _isSubscribed;
  }

  @override
  Future<bool> restorePurchases() async {
    _controller.add(_isSubscribed);
    return _isSubscribed;
  }

  /// Test-only escape hatch to simulate an externally-granted/expired
  /// entitlement without going through [purchase].
  void debugSetSubscribed(bool value) {
    _isSubscribed = value;
    _controller.add(value);
  }
}
