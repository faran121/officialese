import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/router.dart';
import 'package:officialese/features/billing/presentation/controllers/scan_usage_controller.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';

// Kept in its own file (rather than alongside the "scan allowed" test in
// sample_letter_picker_screen_test.dart): the two scenarios interact badly
// when run as separate `testWidgets` in the same file — the first test's
// async work still resolves during the second's run and its pumpAndSettle
// never quiesces. Dart test files share an isolate across `testWidgets`
// cases, so a real fix would need to track down what leaks; splitting the
// file sidesteps it cleanly since each file gets a fresh isolate.
void main() {
  testWidgets('once the free monthly limit is reached, tapping a letter opens '
      'the paywall instead of scanning', (tester) async {
    final container = ProviderContainer(
      overrides: [
        initialSettingsProvider.overrideWithValue(
          const AppSettings(onboardingCompleted: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OfficialeseApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Exhaust the free monthly limit before opening the picker.
    await container.read(scanUsageControllerProvider.future);
    final scanController = container.read(scanUsageControllerProvider.notifier);
    for (var i = 0; i < 5; i++) {
      await scanController.requestScan(isPro: false);
    }

    final router = container.read(routerProvider);
    router.push(AppRoutes.samples);
    await tester.pumpAndSettle();

    expect(
      find.text(
        "You've used your free scans this month — upgrade to Pro "
        'for unlimited scans.',
      ),
      findsOneWidget,
    );

    final trafficFine = find.text('Traffic fine');
    await tester.scrollUntilVisible(trafficFine, 200);
    await tester.tap(trafficFine);
    await tester.pumpAndSettle();

    expect(find.text('Upgrade to Pro'), findsOneWidget);
    expect(find.text('Action needed — not urgent'), findsNothing);
  });
}
