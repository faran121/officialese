import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/theme.dart';
import 'package:officialese/features/billing/presentation/screens/paywall_screen.dart';
import 'package:officialese/services/billing/billing_service.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(highContrast: false),
        darkTheme: AppTheme.dark(highContrast: false),
        home: const PaywallScreen(),
      ),
    ),
  );
  return container;
}

void main() {
  group('PaywallScreen', () {
    testWidgets('shows benefits and packages for a free user', (tester) async {
      await _pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('Upgrade to Pro'), findsOneWidget);
      expect(find.text('Officialese Pro — Monthly'), findsOneWidget);
      expect(find.text('Officialese Pro — Annual'), findsOneWidget);
      expect(find.text('Restore purchases'), findsOneWidget);
    });

    testWidgets('purchasing a package updates entitlement and pops', (
      tester,
    ) async {
      final billing = MockBillingService();
      final container = ProviderContainer(
        overrides: [billingServiceProvider.overrideWithValue(billing)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(highContrast: false),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const PaywallScreen(),
                      ),
                    ),
                    child: const Text('open paywall'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open paywall'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Officialese Pro — Monthly'));
      await tester.pumpAndSettle();

      expect(await billing.isSubscribed(), isTrue);
      // The screen popped back to the opener after a successful purchase.
      expect(find.text('open paywall'), findsOneWidget);
      expect(find.text('Upgrade to Pro'), findsNothing);
    });

    testWidgets('shows the already-Pro state without a purchase list', (
      tester,
    ) async {
      final billing = MockBillingService()..debugSetSubscribed(true);
      await _pump(
        tester,
        overrides: [billingServiceProvider.overrideWithValue(billing)],
      );
      await tester.pumpAndSettle();

      expect(find.text("You're on Officialese Pro"), findsOneWidget);
      expect(find.text('Officialese Pro — Monthly'), findsNothing);
    });
  });
}
