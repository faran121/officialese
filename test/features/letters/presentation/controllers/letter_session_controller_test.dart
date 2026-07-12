import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/cases/presentation/controllers/case_controller.dart';
import 'package:officialese/features/letters/domain/entities/letter_upload.dart';
import 'package:officialese/features/letters/presentation/controllers/letter_session_controller.dart';
import 'package:officialese/features/reminders/presentation/controllers/reminders_controller.dart';
import 'package:officialese/features/replies/domain/entities/drafted_reply.dart';
import 'package:officialese/features/replies/presentation/controllers/reply_controller.dart';
import 'package:officialese/features/settings/presentation/controllers/settings_controller.dart';
import 'package:officialese/services/analytics/analytics_service.dart';
import 'package:officialese/services/notifications/notification_service.dart';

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

    test('deleteLetter removes it from recent, clears current, and cascades '
        'to its reminder, case links, and reply draft', () async {
      final notifications = MockNotificationService();
      final container = ProviderContainer(
        overrides: [
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.returning(
              analysisFixture(fields: [deadlineFixture()]),
            ),
          ),
          notificationServiceProvider.overrideWithValue(notifications),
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
      // scheduleForLetter is fire-and-forget from the session controller.
      await container.read(remindersControllerProvider.future);
      await Future<void>.delayed(Duration.zero);
      final recent = container.read(letterSessionControllerProvider).recent;
      final letterA = recent.last; // 'letter_0', analyzed first
      final letterB = recent.first; // 'letter_1', analyzed second

      // Same reference number auto-proposes a link; confirm it.
      final caseController = container.read(caseControllerProvider.notifier);
      await caseController.confirm(
        caseController.suggestionsFor(letterA.id).single,
      );
      session.open(letterA);
      await container
          .read(replyControllerProvider.notifier)
          .draft(letter: letterA, intent: ReplyIntent.confirmReceipt);

      await session.deleteLetter(letterA.id);

      final state = container.read(letterSessionControllerProvider);
      expect(state.recent.map((l) => l.id), [letterB.id]);
      expect(state.current, isNull);
      expect(
        container
            .read(remindersControllerProvider)
            .value!
            .map((r) => r.letterId),
        [letterB.id],
      );
      expect(container.read(caseControllerProvider).links, isEmpty);
      expect(container.read(replyControllerProvider), isNull);
    });

    test('deleteAllLetters wipes recent, current, reminders, links, and the '
        'reply draft', () async {
      final notifications = MockNotificationService();
      final container = ProviderContainer(
        overrides: [
          letterRepositoryProvider.overrideWithValue(
            FakeLetterRepository.returning(
              analysisFixture(fields: [deadlineFixture()]),
            ),
          ),
          notificationServiceProvider.overrideWithValue(notifications),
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
      // scheduleForLetter is fire-and-forget from the session controller.
      await container.read(remindersControllerProvider.future);
      await Future<void>.delayed(Duration.zero);
      final letterA = container
          .read(letterSessionControllerProvider)
          .recent
          .last;
      final caseController = container.read(caseControllerProvider.notifier);
      await caseController.confirm(
        caseController.suggestionsFor(letterA.id).single,
      );
      await container
          .read(replyControllerProvider.notifier)
          .draft(letter: letterA, intent: ReplyIntent.confirmReceipt);

      await session.deleteAllLetters();

      final state = container.read(letterSessionControllerProvider);
      expect(state.recent, isEmpty);
      expect(state.current, isNull);
      expect(container.read(remindersControllerProvider).value, isEmpty);
      expect(container.read(caseControllerProvider).links, isEmpty);
      expect(container.read(replyControllerProvider), isNull);
    });
  });
}
