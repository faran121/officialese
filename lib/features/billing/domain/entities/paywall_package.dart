/// Display-ready purchase option, mapped from whatever the store SDK
/// returns (RevenueCat `Package` in production, a fixed list in the mock).
class PaywallPackage {
  const PaywallPackage({
    required this.id,
    required this.title,
    required this.priceLabel,
    required this.periodLabel,
  });

  final String id;
  final String title;
  final String priceLabel;
  final String periodLabel;
}
