import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/core/errors/failure.dart';
import 'package:officialese/features/letters/domain/entities/analyzed_letter.dart';
import 'package:officialese/features/replies/domain/entities/drafted_reply.dart';
import 'package:officialese/features/replies/domain/repositories/reply_repository.dart';
import 'package:officialese/features/replies/presentation/controllers/reply_controller.dart';
import 'package:officialese/services/analytics/analytics_service.dart';

import '../../../letters/presentation/fixtures.dart';

void main() {
  group('ReplyController', () {
    test('starts with no draft', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(replyControllerProvider), isNull);
    });

    test('draft succeeds and logs a reply_drafted analytics event', () async {
      final analytics = MockAnalyticsService();
      final container = ProviderContainer(
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
      );
      addTearDown(container.dispose);

      await container
          .read(replyControllerProvider.notifier)
          .draft(
            letter: analyzedLetterFixture(analysisFixture()),
            intent: ReplyIntent.confirmReceipt,
          );

      expect(
        container.read(replyControllerProvider),
        isA<AsyncData<DraftedReply>>(),
      );
      expect(analytics.logged.map((e) => e.$1), contains('reply_drafted'));
    });

    test('a failed draft surfaces as AsyncError and logs nothing', () async {
      final analytics = MockAnalyticsService();
      final container = ProviderContainer(
        overrides: [
          replyRepositoryProvider.overrideWithValue(_FailingReplyRepository()),
          analyticsServiceProvider.overrideWithValue(analytics),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(replyControllerProvider.notifier)
          .draft(
            letter: analyzedLetterFixture(analysisFixture()),
            intent: ReplyIntent.confirmReceipt,
          );

      expect(container.read(replyControllerProvider), isA<AsyncError>());
      expect(analytics.logged, isEmpty);
    });

    test('markSentByUser flips status without re-drafting', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(replyControllerProvider.notifier);

      await controller.draft(
        letter: analyzedLetterFixture(analysisFixture()),
        intent: ReplyIntent.confirmReceipt,
      );
      controller.markSentByUser();

      expect(
        container.read(replyControllerProvider)?.value?.status,
        DraftedReplyStatus.sentByUser,
      );
    });

    test('clear resets to no draft', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(replyControllerProvider.notifier);

      await controller.draft(
        letter: analyzedLetterFixture(analysisFixture()),
        intent: ReplyIntent.confirmReceipt,
      );
      controller.clear();

      expect(container.read(replyControllerProvider), isNull);
    });
  });
}

class _FailingReplyRepository implements ReplyRepository {
  @override
  Future<Either<Failure, DraftedReply>> draftReply({
    required AnalyzedLetter letter,
    required ReplyIntent intent,
  }) async => const Left(AnalysisFailure("We couldn't draft this reply."));
}
