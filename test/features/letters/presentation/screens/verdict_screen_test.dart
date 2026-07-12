import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/app/theme.dart';
import 'package:officialese/features/letters/domain/entities/letter_category.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';
import 'package:officialese/features/letters/domain/entities/urgency_tier.dart';
import 'package:officialese/features/letters/presentation/controllers/letter_session_controller.dart';
import 'package:officialese/features/letters/presentation/screens/verdict_screen.dart';

import '../fixtures.dart';

const _upload = LetterUpload(id: 'seed', source: LetterSource.fileUpload);

Future<ProviderContainer> _pumpVerdict(
  WidgetTester tester, {
  List<Override> overrides = const [],
  bool darkMode = false,
}) async {
  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(highContrast: false),
        darkTheme: AppTheme.dark(highContrast: false),
        themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
        home: const VerdictScreen(),
      ),
    ),
  );
  return container;
}

void main() {
  group('VerdictScreen', () {
    // The standards require verdict UI checked in both light and dark mode.
    for (final darkMode in [false, true]) {
      testWidgets('shows the calm verdict for all three tiers '
          '(dark: $darkMode)', (tester) async {
        final labels = {
          UrgencyTier.routine: 'Routine — no action needed',
          UrgencyTier.actionNeeded: 'Action needed — not urgent',
          UrgencyTier.urgent: 'Urgent — act now',
        };
        final container = await _pumpVerdict(tester, darkMode: darkMode);

        for (final MapEntry(key: tier, value: label) in labels.entries) {
          container
              .read(letterSessionControllerProvider.notifier)
              .open(analyzedLetterFixture(analysisFixture(tier: tier)));
          await tester.pumpAndSettle();

          expect(find.text(label), findsOneWidget, reason: '$tier banner');
          expect(
            find.text('One document is needed before the deadline.'),
            findsOneWidget,
          );
          // The disclaimer is on every result screen, no exception.
          expect(
            find.textContaining('not legal or tax advice'),
            findsOneWidget,
          );
        }
      });
    }

    testWidgets('shows deadline with countdown and source snippet', (
      tester,
    ) async {
      final container = await _pumpVerdict(tester);
      container
          .read(letterSessionControllerProvider.notifier)
          .open(
            analyzedLetterFixture(
              analysisFixture(
                fields: [
                  deadlineFixture(
                    date: DateTime.now().add(const Duration(days: 14)),
                  ),
                ],
                consequence: 'The deduction may be refused.',
              ),
            ),
          );
      await tester.pumpAndSettle();

      expect(find.text('Deadline'), findsOneWidget);
      expect(find.textContaining('days left'), findsOneWidget);
      expect(find.text('From your letter'), findsOneWidget);
      expect(
        find.textContaining('bis zum 15.08.2026 nachzureichen'),
        findsOneWidget,
      );
      expect(find.text('If you ignore this'), findsOneWidget);
      expect(find.text('The deduction may be refused.'), findsOneWidget);
    });

    testWidgets('discloses low confidence instead of presenting fact', (
      tester,
    ) async {
      final container = await _pumpVerdict(tester);
      container
          .read(letterSessionControllerProvider.notifier)
          .open(
            analyzedLetterFixture(
              analysisFixture(
                fields: [
                  deadlineFixture(
                    confidence: 0.35,
                    value: 'could not be read confidently from the letter',
                  ),
                ],
              ),
            ),
          );
      await tester.pumpAndSettle();

      expect(find.textContaining("couldn't confirm"), findsOneWidget);
      expect(find.textContaining('days left'), findsNothing);
    });

    testWidgets('shows professional consultation banner for high stakes', (
      tester,
    ) async {
      final container = await _pumpVerdict(tester);
      container
          .read(letterSessionControllerProvider.notifier)
          .open(
            analyzedLetterFixture(
              analysisFixture(
                tier: UrgencyTier.urgent,
                category: LetterCategory.legalCourt,
                consultationRecommended: true,
              ),
            ),
          );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('consulting a qualified professional'),
        findsOneWidget,
      );
    });

    testWidgets('shows the loading state while the engine reads', (
      tester,
    ) async {
      final container = await _pumpVerdict(
        tester,
        overrides: [
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.pending(),
          ),
        ],
      );
      // Intentionally unawaited: the future never completes.
      // ignore: unawaited_futures
      container.read(letterSessionControllerProvider.notifier).analyze(_upload);
      await tester.pump();

      expect(find.text('Reading your letter…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows the cautious error state, never a raw exception', (
      tester,
    ) async {
      final container = await _pumpVerdict(
        tester,
        overrides: [
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.failing(),
          ),
        ],
      );
      await container
          .read(letterSessionControllerProvider.notifier)
          .analyze(_upload);
      await tester.pumpAndSettle();

      expect(find.text("We didn't want to guess"), findsOneWidget);
      expect(
        find.textContaining("couldn't fully process this letter"),
        findsOneWidget,
      );
      expect(find.textContaining('Exception'), findsNothing);
    });

    testWidgets('language switcher re-runs the analysis in a new language', (
      tester,
    ) async {
      final repository = FakeLetterRepository.returning(analysisFixture());
      final container = await _pumpVerdict(
        tester,
        overrides: [letterRepositoryProvider.overrideWithValue(repository)],
      );
      await container
          .read(letterSessionControllerProvider.notifier)
          .analyze(_upload);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.translate));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deutsch').last);
      await tester.pumpAndSettle();

      expect(repository.languagesRequested, ['en', 'de']);
    });
  });
}
