import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';
import 'package:officialese/features/letters/presentation/controllers/letter_session_controller.dart';
import 'package:officialese/features/settings/presentation/controllers/settings_controller.dart';
import 'package:officialese/services/analytics/analytics_service.dart';

import '../fixtures.dart';

const _upload = LetterUpload(id: 'seed', source: LetterSource.fileUpload);

void main() {
  group('LetterSessionController', () {
    test('starts with no current analysis and an empty recent list', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(letterSessionControllerProvider);
      expect(state.current, isNull);
      expect(state.recent, isEmpty);
    });

    test('a successful analysis becomes current and joins recent', () async {
      final container = ProviderContainer(
        overrides: [
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.returning(analysisFixture()),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(letterSessionControllerProvider.notifier)
          .analyze(_upload);

      final state = container.read(letterSessionControllerProvider);
      expect(
        state.current?.value?.analysis.issuingBody,
        'Finanzamt Musterstadt',
      );
      expect(state.recent, hasLength(1));
    });

    test('logs a letter_scanned analytics event on success', () async {
      final analytics = MockAnalyticsService();
      final container = ProviderContainer(
        overrides: [
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.returning(analysisFixture()),
          ),
          analyticsServiceProvider.overrideWithValue(analytics),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(letterSessionControllerProvider.notifier)
          .analyze(_upload);

      expect(analytics.logged.map((e) => e.$1), contains('letter_scanned'));
    });

    test(
      'a failed analysis surfaces the failure and stays out of recent',
      () async {
        final container = ProviderContainer(
          overrides: [
            letterRepositoryProvider.overrideWithValue(
              FakeLetterRepository.failing(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(letterSessionControllerProvider.notifier)
            .analyze(_upload);

        final state = container.read(letterSessionControllerProvider);
        expect(state.current?.error, isA<AnalysisFailure>());
        expect(state.recent, isEmpty);
      },
    );

    test(
      'reExplain re-runs in the new language and replaces the entry',
      () async {
        final repository = FakeLetterRepository.returning(analysisFixture());
        final container = ProviderContainer(
          overrides: [letterRepositoryProvider.overrideWithValue(repository)],
        );
        addTearDown(container.dispose);
        final controller = container.read(
          letterSessionControllerProvider.notifier,
        );

        await controller.analyze(_upload);
        await controller.reExplain('ur');

        expect(repository.languagesRequested, ['en', 'ur']);
        final state = container.read(letterSessionControllerProvider);
        expect(state.current?.value?.analysis.explanationLanguage, 'ur');
        // Replaced, not duplicated.
        expect(state.recent, hasLength(1));
        // The choice sticks app-wide.
        expect(
          container.read(settingsControllerProvider).explanationLanguage,
          'ur',
        );
      },
    );

    test(
      'open() shows an already-analyzed letter without re-running',
      () async {
        final repository = FakeLetterRepository.returning(analysisFixture());
        final container = ProviderContainer(
          overrides: [letterRepositoryProvider.overrideWithValue(repository)],
        );
        addTearDown(container.dispose);
        final controller = container.read(
          letterSessionControllerProvider.notifier,
        );
        final letter = analyzedLetterFixture(analysisFixture());

        controller.open(letter);

        expect(
          container.read(letterSessionControllerProvider).current?.value,
          letter,
        );
        expect(repository.languagesRequested, isEmpty);
      },
    );
  });
}
