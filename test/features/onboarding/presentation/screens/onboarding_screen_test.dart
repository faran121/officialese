import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';
import 'package:officialese/features/settings/presentation/controllers/settings_controller.dart';

void main() {
  testWidgets('onboarding: language selection is the very first interaction, '
      'and completing lands on Home with the language persisted', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OfficialeseApp(),
      ),
    );
    await tester.pumpAndSettle();

    // First interaction: the language list, before any slides.
    expect(find.text('Deutsch'), findsOneWidget);
    expect(find.text('اردو'), findsOneWidget);
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();

    // Three slides, then get started.
    expect(find.text('Scan any official letter'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Scan a letter'), findsOneWidget);
    final settings = container.read(settingsControllerProvider);
    expect(settings.onboardingCompleted, isTrue);
    expect(settings.explanationLanguage, 'de');
    final persisted = await container.read(settingsRepositoryProvider).load();
    expect(persisted.onboardingCompleted, isTrue);
    expect(persisted.explanationLanguage, 'de');
  });

  testWidgets('an onboarded user starts on Home, not onboarding', (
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

    expect(find.text('Scan a letter'), findsOneWidget);
    expect(find.text('Deutsch'), findsNothing);
  });
}
