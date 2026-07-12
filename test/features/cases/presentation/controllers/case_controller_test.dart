import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/cases/presentation/controllers/case_controller.dart';
import 'package:officialese/features/letters/domain/entities/analyzed_letter.dart';
import 'package:officialese/features/letters/presentation/controllers/letter_session_controller.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';
import 'package:officialese/services/analytics/analytics_service.dart';

import '../../../letters/presentation/fixtures.dart';

AnalyzedLetter _letter(String id, {String? reference = '123/456'}) {
  return AnalyzedLetter(
    id: id,
    upload: const LetterUpload(id: 'seed', source: LetterSource.fileUpload),
    analysis: analysisFixture(referenceNumber: reference),
    analyzedAt: DateTime(2026, 7, 12),
  );
}

void main() {
  group('CaseController', () {
    test(
      'suggests but never links silently; confirm creates the link',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final controller = container.read(caseControllerProvider.notifier);

        controller.suggestForLetter(
          newLetter: _letter('b'),
          existingLetters: [_letter('a')],
        );

        // Suggestion exists; no link yet — nothing is auto-linked.
        final suggestions = controller.suggestionsFor('b');
        expect(suggestions, hasLength(1));
        expect(container.read(caseControllerProvider).links, isEmpty);

        await controller.confirm(suggestions.single);

        expect(container.read(caseControllerProvider).links, hasLength(1));
        expect(controller.suggestionsFor('b'), isEmpty);
        // Persisted.
        expect(
          await container.read(caseLinkRepositoryProvider).loadAll(),
          hasLength(1),
        );
      },
    );

    test('dismiss removes the suggestion and does not re-propose it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(caseControllerProvider.notifier);

      controller.suggestForLetter(
        newLetter: _letter('b'),
        existingLetters: [_letter('a')],
      );
      controller.dismiss(controller.suggestionsFor('b').single);
      expect(controller.suggestionsFor('b'), isEmpty);
      expect(container.read(caseControllerProvider).links, isEmpty);

      // Re-running suggestions does not bring the dismissed pair back.
      controller.suggestForLetter(
        newLetter: _letter('b'),
        existingLetters: [_letter('a')],
      );
      expect(controller.suggestionsFor('b'), isEmpty);
    });

    test(
      'caseMembersOf follows confirmed links transitively (A-B-C)',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final controller = container.read(caseControllerProvider.notifier);

        controller.suggestForLetter(
          newLetter: _letter('b'),
          existingLetters: [_letter('a')],
        );
        await controller.confirm(controller.suggestionsFor('b').single);
        controller.suggestForLetter(
          newLetter: _letter('c'),
          existingLetters: [_letter('b')],
        );
        await controller.confirm(controller.suggestionsFor('c').single);

        final members = container
            .read(caseControllerProvider)
            .caseMembersOf('a');
        expect(members, containsAll(['a', 'b', 'c']));
      },
    );

    test('caseMembersOf is empty for an unlinked letter', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        container.read(caseControllerProvider).caseMembersOf('lonely'),
        isEmpty,
      );
    });

    test('logs a case_link_confirmed analytics event', () async {
      final analytics = MockAnalyticsService();
      final container = ProviderContainer(
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
      );
      addTearDown(container.dispose);
      final controller = container.read(caseControllerProvider.notifier);

      controller.suggestForLetter(
        newLetter: _letter('b'),
        existingLetters: [_letter('a')],
      );
      await controller.confirm(controller.suggestionsFor('b').single);

      expect(
        analytics.logged.map((e) => e.$1),
        contains('case_link_confirmed'),
      );
    });

    test(
      'deleteLinksInvolving removes only links and suggestions touching that letter',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final controller = container.read(caseControllerProvider.notifier);

        controller.suggestForLetter(
          newLetter: _letter('b'),
          existingLetters: [_letter('a')],
        );
        await controller.confirm(controller.suggestionsFor('b').single);
        controller.suggestForLetter(
          newLetter: _letter('d'),
          existingLetters: [_letter('c')],
        );

        await controller.deleteLinksInvolving('b');

        expect(container.read(caseControllerProvider).links, isEmpty);
        expect(controller.suggestionsFor('d'), hasLength(1));
        expect(
          await container.read(caseLinkRepositoryProvider).loadAll(),
          isEmpty,
        );
      },
    );

    test('deleteAllLinks wipes every link and suggestion', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(caseControllerProvider.notifier);

      controller.suggestForLetter(
        newLetter: _letter('b'),
        existingLetters: [_letter('a')],
      );
      await controller.confirm(controller.suggestionsFor('b').single);
      controller.suggestForLetter(
        newLetter: _letter('d'),
        existingLetters: [_letter('c')],
      );

      await controller.deleteAllLinks();

      final state = container.read(caseControllerProvider);
      expect(state.links, isEmpty);
      expect(state.suggestions, isEmpty);
      expect(
        await container.read(caseLinkRepositoryProvider).loadAll(),
        isEmpty,
      );
    });
  });

  test(
    'analyzing a letter proposes a link against a prior matching letter',
    () async {
      final container = ProviderContainer(
        overrides: [
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.returning(analysisFixture()),
          ),
        ],
      );
      addTearDown(container.dispose);
      final session = container.read(letterSessionControllerProvider.notifier);

      await session.analyze(
        const LetterUpload(id: 'first', source: LetterSource.fileUpload),
      );
      await session.analyze(
        const LetterUpload(id: 'second', source: LetterSource.fileUpload),
      );

      // Both letters share the fixture's reference number, so the second
      // analysis proposes a link back to the first — awaiting confirmation.
      final state = container.read(caseControllerProvider);
      expect(state.suggestions, hasLength(1));
      expect(state.links, isEmpty);
    },
  );
}
