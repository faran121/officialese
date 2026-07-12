import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/theme.dart';
import 'package:officialese/features/cases/presentation/controllers/case_controller.dart';
import 'package:officialese/features/cases/presentation/screens/case_timeline_screen.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';
import 'package:officialese/features/letters/presentation/controllers/letter_session_controller.dart';

import '../../../letters/presentation/fixtures.dart';

Future<ProviderContainer> _pump(WidgetTester tester, String letterId) async {
  final container = ProviderContainer(
    overrides: [
      letterRepositoryProvider.overrideWithValue(
        FakeLetterRepository.returning(analysisFixture()),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(highContrast: false),
        home: CaseTimelineScreen(letterId: letterId),
      ),
    ),
  );
  return container;
}

void main() {
  group('CaseTimelineScreen', () {
    testWidgets('shows the stands-alone state for an unlinked letter', (
      tester,
    ) async {
      await _pump(tester, 'letter_0');
      await tester.pumpAndSettle();

      expect(find.text('This letter stands on its own'), findsOneWidget);
    });

    testWidgets('lists linked letters in chronological order', (tester) async {
      final container = await _pump(tester, 'letter_0');
      final session = container.read(letterSessionControllerProvider.notifier);

      // Two matching letters analyzed this session, then confirmed as linked.
      await session.analyze(
        const LetterUpload(id: 'a', source: LetterSource.fileUpload),
      );
      await session.analyze(
        const LetterUpload(id: 'b', source: LetterSource.fileUpload),
      );
      final controller = container.read(caseControllerProvider.notifier);
      await controller.confirm(controller.suggestionsFor('letter_1').single);

      // Rebuild the screen against the now-linked pair.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(highContrast: false),
            home: const CaseTimelineScreen(letterId: 'letter_0'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('This letter stands on its own'), findsNothing);
      expect(find.text('Finanzamt Musterstadt'), findsNWidgets(2));
    });
  });
}
