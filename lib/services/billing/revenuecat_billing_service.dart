import 'dart:async';

import 'package:purchases_flutter/purchases_flutter.dart';

import '../../features/billing/domain/entities/paywall_package.dart';
import 'billing_service.dart';

/// Entitlement identifier configured in the RevenueCat dashboard.
const proEntitlementId = 'pro';

/// Real implementation over RevenueCat. `configure` must be called once at
/// app startup (in main.dart, before this is used) with the platform API
/// key — that key is a public, client-safe RevenueCat identifier, not a
/// secret; it authorizes purchases only, nothing server-side.
class RevenueCatBillingService implements BillingService {
  final _controller = StreamController<bool>.broadcast();
  bool? _lastKnown;

  @override
  Future<void> initialize() async {
    Purchases.addCustomerInfoUpdateListener((info) {
      final isPro = _isEntitled(info);
      _lastKnown = isPro;
      _controller.add(isPro);
    });
    _lastKnown = _isEntitled(await Purchases.getCustomerInfo());
  }

  @override
  Future<bool> isSubscribed() async {
    if (_lastKnown != null) return _lastKnown!;
    return _isEntitled(await Purchases.getCustomerInfo());
  }

  @override
  Stream<bool> entitlementChanges() async* {
    if (_lastKnown != null) yield _lastKnown!;
    yield* _controller.stream;
  }

  @override
  Future<List<PaywallPackage>> fetchPackages() async {
    final offerings = await Purchases.getOfferings();
    final current = offerings.current;
    if (current == null) return const [];
    return [
      for (final package in current.availablePackages)
        PaywallPackage(
          id: package.identifier,
          title: package.storeProduct.title,
          priceLabel: package.storeProduct.priceString,
          periodLabel: _periodLabel(package.packageType),
        ),
    ];
  }

  @override
  Future<bool?> purchase(String packageId) async {
    final offerings = await Purchases.getOfferings();
    final package = offerings.current?.getPackage(packageId);
    if (package == null) return null;

    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      final isPro = _isEntitled(result.customerInfo);
      _lastKnown = isPro;
      _controller.add(isPro);
      return isPro;
    } on PurchasesErrorCode {
      // Cancelled or failed purchase: no entitlement change to report.
      return null;
    }
  }

  @override
  Future<bool> restorePurchases() async {
    final info = await Purchases.restorePurchases();
    final isPro = _isEntitled(info);
    _lastKnown = isPro;
    _controller.add(isPro);
    return isPro;
  }

  bool _isEntitled(CustomerInfo info) =>
      info.entitlements.active.containsKey(proEntitlementId);

  String _periodLabel(PackageType type) => switch (type) {
    PackageType.annual => 'per year',
    PackageType.monthly => 'per month',
    PackageType.weekly => 'per week',
    PackageType.lifetime => 'one-time',
    _ => '',
  };
}
