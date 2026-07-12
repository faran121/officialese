import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/router.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';

void main() {
  testWidgets('shows remaining free scans and lets a scan through', (
    tester,
  ) async {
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

    final router = container.read(routerProvider);
    router.push(AppRoutes.samples);
    await tester.pumpAndSettle();

    expect(find.text('5 free scans left this month'), findsOneWidget);

    final trafficFine = find.text('Traffic fine');
    await tester.scrollUntilVisible(trafficFine, 200);
    await tester.tap(trafficFine);
    await tester.pumpAndSettle();

    // The scan was allowed through to the verdict screen.
    expect(find.text('Action needed — not urgent'), findsOneWidget);
  });
}
