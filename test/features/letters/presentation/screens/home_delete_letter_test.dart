import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/app.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/letters/presentation/controllers/letter_session_controller.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';

import '../fixtures.dart';

/// A dedicated file, kept apart from the other Home widget-test files, since
/// this project has seen testWidgets cases leak state across each other
/// within a single file (see sample_letter_picker_*_test.dart for the same
/// workaround).
void main() {
  testWidgets(
    'deleting a recent letter asks for confirmation, then removes it',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          initialSettingsProvider.overrideWithValue(
            const AppSettings(onboardingCompleted: true),
          ),
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.returning(analysisFixture()),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(letterSessionControllerProvider.notifier)
          .analyze(uploadFixture);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const OfficialeseApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Finanzamt Musterstadt'), findsOneWidget);

      // Dismissing the confirmation keeps the letter.
      await tester.tap(find.byTooltip('Delete letter'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this letter?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Finanzamt Musterstadt'), findsOneWidget);

      // Confirming removes it.
      await tester.tap(find.byTooltip('Delete letter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Finanzamt Musterstadt'), findsNothing);
      expect(find.text('Letters you scan will appear here.'), findsOneWidget);
    },
  );
}
